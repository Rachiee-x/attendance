"use server";

import { createClient } from "@/lib/supabase/server";
import { revalidatePath } from "next/cache";

export async function getProfile() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return null;

  const { data } = await supabase
    .from("profiles")
    .select("id, full_name, section_id, onboarding_completed, attendance_sharing_enabled")
    .eq("id", user.id)
    .single();

  return data ?? null;
}

export async function getSections() {
  const supabase = await createClient();
  const { data } = await supabase
    .from("sections")
    .select("id, name")
    .order("name");
  return data ?? [];
}

// Step 1: save name + section, create subject rows, return subjects for step 2
export async function saveProfileAndSubjects(prevState: unknown, formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return { error: "Unauthorized" };

  const section_id = formData.get("section_id") as string;
  const full_name  = (formData.get("full_name") as string)?.trim();

  if (!section_id)   return { error: "Please select a section" };
  if (!full_name)    return { error: "Please enter your name" };

  // Save profile (not yet marking onboarding_completed — that happens after step 2)
  const { error: profileError } = await supabase
    .from("profiles")
    .upsert({
      id: user.id,
      full_name,
      section_id,
      onboarding_completed: false,
      updated_at: new Date().toISOString(),
    });

  if (profileError) return { error: profileError.message };

  // Get unique subjects from timetable
  const { data: timetable, error: ttError } = await supabase
    .from("timetable_entries")
    .select("subject_name, is_lab")
    .eq("section_id", section_id)
    .eq("active", true);

  if (ttError) return { error: ttError.message };

  // Deduplicate by subject_name
  const seen = new Set<string>();
  const subjectsToInsert = (timetable ?? [])
    .filter(({ subject_name }) => {
      if (seen.has(subject_name)) return false;
      seen.add(subject_name);
      return true;
    })
    .map(({ subject_name, is_lab }) => ({
      user_id: user.id,
      section_id,
      name: subject_name,
      is_lab,
      attended: 0,
      conducted: 0,
    }));

  if (subjectsToInsert.length > 0) {
    const { error: subError } = await supabase
      .from("subjects")
      .upsert(subjectsToInsert, { onConflict: "user_id,name", ignoreDuplicates: true });

    if (subError) return { error: subError.message };
  }

  // Return subjects so the client can render step 2
  const { data: subjects } = await supabase
    .from("subjects")
    .select("id, name, is_lab")
    .eq("user_id", user.id)
    .order("name");

  return { success: true, subjects: subjects ?? [] };
}

// Step 2: save previous attendance for each subject and mark onboarding done
export async function savePreviousAttendance(
  entries: { subject_id: string; conducted: number; attended: number }[]
) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return { error: "Unauthorized" };

  // Validate all entries
  for (const e of entries) {
    if (e.attended < 0 || e.conducted < 0)
      return { error: "Values cannot be negative" };
    if (e.attended > e.conducted)
      return { error: "Attended cannot exceed conducted" };
  }

  // Only insert rows where at least one value > 0 (skip untouched subjects)
  const toInsert = entries
    .filter(e => e.conducted > 0)
    .map(e => ({
      user_id:         user.id,
      subject_id:      e.subject_id,
      conducted_units: e.conducted,
      attended_units:  e.attended,
    }));

  if (toInsert.length > 0) {
    const { error: prevErr } = await supabase
      .from("previous_attendance")
      .upsert(toInsert, { onConflict: "user_id,subject_id" });

    if (prevErr) return { error: prevErr.message };
  }

  // Also update the subjects.attended / conducted columns to reflect previous data
  // so the dashboard shows correct totals immediately
  for (const e of entries.filter(e => e.conducted > 0)) {
    await supabase
      .from("subjects")
      .update({ attended: e.attended, conducted: e.conducted })
      .eq("id", e.subject_id)
      .eq("user_id", user.id);
  }

  // Mark onboarding complete
  const { error: profileErr } = await supabase
    .from("profiles")
    .update({ onboarding_completed: true, updated_at: new Date().toISOString() })
    .eq("id", user.id);

  if (profileErr) return { error: profileErr.message };

  revalidatePath("/");
  return { success: true };
}

export async function getTimetableForSection(section_id: string) {
  const supabase = await createClient();
  const { data } = await supabase
    .from("timetable_entries")
    .select("id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab")
    .eq("section_id", section_id)
    .eq("active", true)
    .order("day_of_week")
    .order("start_time");
  return data ?? [];
}
