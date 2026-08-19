"use server";

import { createClient } from "@/lib/supabase/server";
import { revalidatePath } from "next/cache";

export async function getSubjects() {
  const supabase = await createClient();

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) return [];

  const { data, error } = await supabase
    .from("subjects")
    .select("id, name, attended, conducted, created_at")
    .eq("user_id", user.id)
    .order("created_at", { ascending: false });

  if (error) {
    console.error("getSubjects error:", error.message);
    return [];
  }

  return data ?? [];
}

export async function addSubject(prevState: unknown, formData: FormData) {
  const supabase = await createClient();

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) return { error: "Unauthorized" };

  const name = formData.get("name") as string;
  const attended = parseInt(formData.get("attended") as string) || 0;
  const conducted = parseInt(formData.get("conducted") as string) || 0;

  if (!name) return { error: "Name is required" };
  if (attended > conducted) return { error: "Attended cannot be greater than conducted" };
  if (attended < 0 || conducted < 0) return { error: "Values cannot be negative" };

  const { error } = await supabase.from("subjects").insert({
    name,
    attended,
    conducted,
    user_id: user.id,
  });

  if (error) return { error: error.message };

  revalidatePath("/");
  return { success: true };
}

export async function updateAttendance(id: string, type: "present" | "absent", _formData?: FormData) {
  const supabase = await createClient();

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) return { error: "Unauthorized" };

  // Fetch the subject, scoped to this user (RLS also enforces this)
  const { data: subject, error: fetchError } = await supabase
    .from("subjects")
    .select("attended, conducted")
    .eq("id", id)
    .eq("user_id", user.id)
    .single();

  if (fetchError || !subject) return { error: "Subject not found" };

  const { error } = await supabase
    .from("subjects")
    .update({
      attended: type === "present" ? subject.attended + 1 : subject.attended,
      conducted: subject.conducted + 1,
      updated_at: new Date().toISOString(),
    })
    .eq("id", id)
    .eq("user_id", user.id);

  if (error) return { error: error.message };

  revalidatePath("/");
  return { success: true };
}

export async function deleteSubject(id: string, _formData?: FormData) {
  const supabase = await createClient();

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) return { error: "Unauthorized" };

  const { error } = await supabase
    .from("subjects")
    .delete()
    .eq("id", id)
    .eq("user_id", user.id);

  if (error) return { error: error.message };

  revalidatePath("/");
  return { success: true };
}
