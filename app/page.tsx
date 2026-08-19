import { createClient } from "@/lib/supabase/server";
import { getSubjects } from "@/app/actions/subject";
import { getProfile, getSections } from "@/app/actions/profile";
import { DashboardView } from "@/components/dashboard/dashboard-view";
import { OnboardingForm } from "@/components/onboarding/onboarding-form";
import Link from "next/link";

export const dynamic = "force-dynamic";
export const revalidate = 0;

export default async function Home() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();

  if (!user) {
    return (
      <main className="min-h-screen flex items-center justify-center">
        <div className="text-center p-6">
          <h1 className="text-3xl font-bold mb-4">Welcome to Attendance</h1>
          <p className="mb-6 text-muted-foreground">
            Sign in or create an account to manage subjects and attendance.
          </p>
          <div className="flex gap-4 justify-center">
            <Link
              href="/login"
              className="inline-block rounded-md px-4 py-2 bg-indigo-600 text-white hover:bg-indigo-700"
            >
              Log in
            </Link>
            <Link
              href="/signup"
              className="inline-block rounded-md px-4 py-2 border border-border hover:bg-card"
            >
              Sign up
            </Link>
          </div>
        </div>
      </main>
    );
  }

  const profile = await getProfile();

  // New user — show onboarding
  if (!profile?.onboarding_completed) {
    const sections = await getSections();
    const defaultName =
      user.user_metadata?.full_name || user.email?.split("@")[0] || "";
    return <OnboardingForm sections={sections} defaultName={defaultName} />;
  }

  const subjects = await getSubjects();
  const displayName = profile.full_name || user.email || "Student";

  return (
    <DashboardView
      subjects={subjects}
      username={displayName}
      sectionId={profile.section_id ?? undefined}
    />
  );
}
