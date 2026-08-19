"use client";

import { SubjectCard } from "./subject-card";
import { AddSubjectModal } from "./add-subject-modal";
import { getSubjects } from "@/app/actions/subject";
import { logout } from "@/app/actions/auth";
import { Button } from "@/components/ui/button";
import { LogOut, Users } from "lucide-react";
import Link from "next/link";

interface DashboardViewProps {
  subjects: Awaited<ReturnType<typeof getSubjects>>;
  username?: string;
  sectionId?: string;
}

export function DashboardView({ subjects, username, sectionId }: DashboardViewProps) {
  const totalAttended  = subjects.reduce((a, s) => a + s.attended,  0);
  const totalConducted = subjects.reduce((a, s) => a + s.conducted, 0);
  const overallPct     = totalConducted === 0 ? 100 : (totalAttended / totalConducted) * 100;

  const safeCount       = subjects.filter(s => (s.conducted === 0 ? 100 : s.attended / s.conducted * 100) >= 75).length;
  const condonationCount = subjects.filter(s => {
    const p = s.conducted === 0 ? 100 : s.attended / s.conducted * 100;
    return p >= 65 && p < 75;
  }).length;
  const detainedCount   = subjects.filter(s => (s.conducted === 0 ? 100 : s.attended / s.conducted * 100) < 65).length;

  return (
    <div className="min-h-screen bg-background p-4 md:p-8 space-y-8">
      {/* Header */}
      <header className="flex justify-between items-center bg-card/50 backdrop-blur p-4 rounded-xl border border-border/50 sticky top-4 z-10">
        <div>
          <h1 className="text-2xl font-bold bg-gradient-to-r from-primary to-purple-400 bg-clip-text text-transparent">
            Attendance
          </h1>
          <p className="text-xs text-muted-foreground">Welcome, {username}</p>
        </div>
        <div className="flex items-center gap-2">
          <Link href="/friends">
            <Button variant="ghost" size="icon" title="Friends">
              <Users className="h-5 w-5" />
            </Button>
          </Link>
          <form action={logout}>
            <Button variant="ghost" size="icon" title="Sign out">
              <LogOut className="h-5 w-5" />
            </Button>
          </form>
        </div>
      </header>

      {/* Overview stats */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
        <div className="bg-card p-5 rounded-xl border flex flex-col items-center justify-center">
          <span className="text-xs text-muted-foreground mb-1">Overall</span>
          <span className={`text-3xl font-bold ${overallPct < 65 ? "text-red-500" : overallPct < 75 ? "text-yellow-500" : "text-green-500"}`}>
            {overallPct.toFixed(1)}%
          </span>
        </div>
        <div className="bg-card p-5 rounded-xl border flex flex-col items-center justify-center">
          <span className="text-xs text-muted-foreground mb-1">Total Classes</span>
          <span className="text-3xl font-bold">{totalConducted}</span>
        </div>
        <div className="bg-card p-5 rounded-xl border flex flex-col items-center justify-center gap-1">
          <div className="flex gap-3 text-sm">
            <span className="text-green-500 font-semibold">{safeCount} Safe</span>
            <span className="text-yellow-500 font-semibold">{condonationCount} Cond.</span>
            <span className="text-red-500 font-semibold">{detainedCount} Det.</span>
          </div>
          <span className="text-xs text-muted-foreground">{subjects.length} subjects</span>
        </div>
        <div className="bg-card p-5 rounded-xl border flex flex-col items-center justify-center">
          <AddSubjectModal />
        </div>
      </div>

      {/* Subject grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
        {subjects.map((sub) => (
          <SubjectCard key={sub.id} subject={sub} />
        ))}
        {subjects.length === 0 && (
          <div className="col-span-full py-20 text-center text-muted-foreground">
            No subjects yet. Click &quot;Add Subject&quot; to get started.
          </div>
        )}
      </div>
    </div>
  );
}
