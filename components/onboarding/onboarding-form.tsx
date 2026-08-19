"use client";

import { useState } from "react";
import { saveProfileAndSubjects, savePreviousAttendance } from "@/app/actions/profile";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { motion, AnimatePresence } from "framer-motion";

interface Section  { id: string; name: string; }
interface Subject  { id: string; name: string; is_lab: boolean; }
interface PrevEntry { subject_id: string; conducted: number; attended: number; }

// ── Step 1: Name + Section ────────────────────────────────────────
function Step1({
  sections,
  defaultName,
  onNext,
}: {
  sections: Section[];
  defaultName?: string;
  onNext: (subjects: Subject[]) => void;
}) {
  const [selected, setSelected] = useState<string | null>(null);
  const [error,    setError]    = useState<string | null>(null);
  const [loading,  setLoading]  = useState(false);

  async function handleSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    setError(null);
    setLoading(true);
    const formData = new FormData(e.currentTarget);
    const result = await saveProfileAndSubjects(null, formData);
    setLoading(false);
    if (result.error) { setError(result.error); return; }
    onNext(result.subjects ?? []);
  }

  return (
    <form onSubmit={handleSubmit} className="space-y-6">
      <div className="space-y-2">
        <Label htmlFor="full_name">Your Name</Label>
        <Input
          id="full_name"
          name="full_name"
          placeholder="e.g. Rachith"
          defaultValue={defaultName}
          required
          className="bg-card border-border/60"
        />
      </div>

      <div className="space-y-2">
        <Label>Your Section</Label>
        <div className="grid grid-cols-2 gap-3">
          {sections.map(sec => (
            <label
              key={sec.id}
              className={`
                flex flex-col items-center justify-center p-6 rounded-xl border-2 cursor-pointer
                transition-all duration-200 select-none
                ${selected === sec.id
                  ? "border-primary bg-primary/10 text-primary"
                  : "border-border/50 bg-card hover:border-primary/40"}
              `}
            >
              <input
                type="radio"
                name="section_id"
                value={sec.id}
                className="sr-only"
                required
                onChange={() => setSelected(sec.id)}
              />
              <span className="text-xl font-bold">{sec.name}</span>
            </label>
          ))}
        </div>
      </div>

      {error && <p className="text-sm text-red-500 text-center">{error}</p>}

      <Button
        type="submit"
        disabled={loading}
        className="w-full bg-gradient-to-r from-violet-600 to-indigo-600 hover:from-violet-700 hover:to-indigo-700"
      >
        {loading ? "Loading subjects..." : "Next →"}
      </Button>
    </form>
  );
}

// ── Step 2: Previous Attendance ───────────────────────────────────
function Step2({
  subjects,
  onBack,
}: {
  subjects: Subject[];
  onBack: () => void;
}) {
  const [entries,  setEntries]  = useState<PrevEntry[]>(
    subjects.map(s => ({ subject_id: s.id, conducted: 0, attended: 0 }))
  );
  const [error,    setError]    = useState<string | null>(null);
  const [loading,  setLoading]  = useState(false);

  function update(idx: number, field: "conducted" | "attended", raw: string) {
    const val = Math.max(0, parseInt(raw) || 0);
    setEntries(prev => {
      const next = [...prev];
      next[idx] = { ...next[idx], [field]: val };
      // Keep attended ≤ conducted
      if (field === "conducted" && next[idx].attended > val) {
        next[idx].attended = val;
      }
      return next;
    });
  }

  async function handleSubmit() {
    setError(null);
    // Validate
    for (let i = 0; i < entries.length; i++) {
      const e = entries[i];
      if (e.attended > e.conducted) {
        setError(`${subjects[i].name}: attended cannot exceed conducted`);
        return;
      }
    }
    setLoading(true);
    const result = await savePreviousAttendance(entries);
    setLoading(false);
    if (result.error) setError(result.error);
    // On success the page will re-render via revalidatePath → dashboard
  }

  const anyFilled = entries.some(e => e.conducted > 0);

  return (
    <div className="space-y-5">
      <div className="space-y-1">
        <p className="text-sm text-muted-foreground">
          Enter how many classes were conducted and how many you attended
          <strong> before</strong> you started using this app.
          Leave at <strong>0</strong> if you are starting fresh.
        </p>
      </div>

      <div className="space-y-3 max-h-[55vh] overflow-y-auto pr-1">
        {subjects.map((sub, idx) => (
          <div
            key={sub.id}
            className="bg-card border border-border/50 rounded-xl p-4 space-y-3"
          >
            <div className="flex items-center gap-2">
              <span className="font-semibold text-sm">{sub.name}</span>
              {sub.is_lab && (
                <span className="text-xs px-1.5 py-0.5 rounded bg-purple-500/20 text-purple-400">
                  Lab
                </span>
              )}
            </div>
            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-1">
                <Label className="text-xs text-muted-foreground">Conducted</Label>
                <Input
                  type="number"
                  min={0}
                  value={entries[idx].conducted || ""}
                  placeholder="0"
                  onChange={e => update(idx, "conducted", e.target.value)}
                  className="bg-background/50 h-9"
                />
              </div>
              <div className="space-y-1">
                <Label className="text-xs text-muted-foreground">Attended</Label>
                <Input
                  type="number"
                  min={0}
                  max={entries[idx].conducted}
                  value={entries[idx].attended || ""}
                  placeholder="0"
                  onChange={e => update(idx, "attended", e.target.value)}
                  className="bg-background/50 h-9"
                />
              </div>
            </div>
            {entries[idx].conducted > 0 && (
              <p className="text-xs text-muted-foreground">
                {((entries[idx].attended / entries[idx].conducted) * 100).toFixed(1)}% so far
              </p>
            )}
          </div>
        ))}
      </div>

      {error && <p className="text-sm text-red-500 text-center">{error}</p>}

      <div className="flex gap-3">
        <Button
          variant="outline"
          className="flex-1"
          onClick={onBack}
          disabled={loading}
        >
          ← Back
        </Button>
        <Button
          className="flex-2 flex-1 bg-gradient-to-r from-violet-600 to-indigo-600 hover:from-violet-700 hover:to-indigo-700"
          onClick={handleSubmit}
          disabled={loading}
        >
          {loading
            ? "Saving..."
            : anyFilled
            ? "Save & Go to Dashboard →"
            : "Skip & Go to Dashboard →"}
        </Button>
      </div>
    </div>
  );
}

// ── Main component ────────────────────────────────────────────────
export function OnboardingForm({
  sections,
  defaultName,
}: {
  sections: Section[];
  defaultName?: string;
}) {
  const [step,     setStep]     = useState<1 | 2>(1);
  const [subjects, setSubjects] = useState<Subject[]>([]);

  const stepLabel = step === 1 ? "Profile Setup" : "Previous Attendance";
  const stepDesc  = step === 1
    ? "Tell us your name and section"
    : "How many classes did you attend before using this app?";

  return (
    <div className="min-h-screen flex items-center justify-center bg-gradient-to-br from-background via-background to-primary/5 p-4">
      <div className="w-full max-w-md">
        {/* Progress */}
        <div className="mb-6 space-y-2">
          <div className="flex justify-between text-xs text-muted-foreground">
            <span>Step {step} of 2</span>
            <span>{stepLabel}</span>
          </div>
          <div className="w-full h-1 bg-border rounded-full">
            <div
              className="h-full bg-primary rounded-full transition-all duration-500"
              style={{ width: step === 1 ? "50%" : "100%" }}
            />
          </div>
          <p className="text-center text-sm text-muted-foreground">{stepDesc}</p>
        </div>

        {/* Heading */}
        <div className="text-center mb-6">
          <h1 className="text-2xl font-bold bg-gradient-to-r from-primary to-purple-400 bg-clip-text text-transparent">
            {step === 1 ? "Welcome to Attendance" : "Previous Classes"}
          </h1>
        </div>

        <div className="bg-card border border-border/50 rounded-2xl p-6 shadow-xl">
          <AnimatePresence mode="wait">
            {step === 1 ? (
              <motion.div
                key="step1"
                initial={{ opacity: 0, x: -20 }}
                animate={{ opacity: 1, x: 0 }}
                exit={{ opacity: 0, x: -20 }}
                transition={{ duration: 0.25 }}
              >
                <Step1
                  sections={sections}
                  defaultName={defaultName}
                  onNext={subs => { setSubjects(subs); setStep(2); }}
                />
              </motion.div>
            ) : (
              <motion.div
                key="step2"
                initial={{ opacity: 0, x: 20 }}
                animate={{ opacity: 1, x: 0 }}
                exit={{ opacity: 0, x: 20 }}
                transition={{ duration: 0.25 }}
              >
                <Step2
                  subjects={subjects}
                  onBack={() => setStep(1)}
                />
              </motion.div>
            )}
          </AnimatePresence>
        </div>
      </div>
    </div>
  );
}
