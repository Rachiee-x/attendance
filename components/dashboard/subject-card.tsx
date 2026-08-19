"use client";

import { updateAttendance, deleteSubject } from "@/app/actions/subject";
import { Card, CardContent, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { Button } from "@/components/ui/button";
import { motion } from "framer-motion";
import { Check, X, Trash2 } from "lucide-react";
import { cn } from "@/lib/utils";

interface Subject {
  id: string;
  name: string;
  attended: number;
  conducted: number;
}

function BunkInfo({ attended, conducted }: { attended: number; conducted: number }) {
  if (conducted === 0) return null;

  const pct = attended / conducted * 100;
  const TARGET = 75;

  // Max classes that can be bunked: floor(attended / 0.75 - conducted)
  const canBunk = Math.max(0, Math.floor(attended / (TARGET / 100) - conducted));

  // Classes needed to reach 75%: ceil((0.75*conducted - attended) / 0.25)
  const needed  = pct >= TARGET
    ? 0
    : Math.ceil(((TARGET / 100) * conducted - attended) / (1 - TARGET / 100));

  if (pct >= TARGET) {
    return (
      <p className="text-xs text-green-500/80 mt-1">
        Can bunk <span className="font-semibold">{canBunk}</span> more class{canBunk !== 1 ? "es" : ""}
      </p>
    );
  }

  return (
    <p className="text-xs text-red-400/80 mt-1">
      Need <span className="font-semibold">{needed}</span> more class{needed !== 1 ? "es" : ""} to reach 75%
    </p>
  );
}

export function SubjectCard({ subject }: { subject: Subject }) {
  const percentage =
    subject.conducted === 0 ? 100 : (subject.attended / subject.conducted) * 100;

  let status      = "Safe";
  let statusColor = "text-green-500";
  if (percentage < 65) {
    status      = "Detained";
    statusColor = "text-red-500";
  } else if (percentage < 75) {
    status      = "Condonation";
    statusColor = "text-yellow-500";
  }

  async function markPresent() { await updateAttendance(subject.id, "present"); }
  async function markAbsent()  { await updateAttendance(subject.id, "absent");  }
  async function handleDelete(){ await deleteSubject(subject.id);               }

  return (
    <motion.div layout initial={{ opacity: 0, scale: 0.9 }} animate={{ opacity: 1, scale: 1 }}>
      <Card className="overflow-hidden glass border-white/5">
        <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
          <CardTitle className="text-lg font-bold truncate">{subject.name}</CardTitle>
          <div className={cn("text-xs font-bold px-2 py-1 rounded-full bg-white/10", statusColor)}>
            {status}
          </div>
        </CardHeader>

        <CardContent>
          <div className="mb-4">
            <div className="text-3xl font-bold">{percentage.toFixed(1)}%</div>
            <div className="text-sm text-muted-foreground">
              {subject.attended} / {subject.conducted} classes attended
            </div>
            <BunkInfo attended={subject.attended} conducted={subject.conducted} />
          </div>

          {/* Progress bar */}
          <div className="w-full h-1.5 bg-white/10 rounded-full overflow-hidden mb-4">
            <div
              className={cn(
                "h-full rounded-full transition-all duration-500",
                percentage < 65 ? "bg-red-500" : percentage < 75 ? "bg-yellow-500" : "bg-green-500"
              )}
              style={{ width: `${Math.min(percentage, 100)}%` }}
            />
          </div>

          <div className="flex gap-2">
            <form action={markPresent} className="flex-1">
              <Button
                variant="outline"
                size="sm"
                className="w-full border-green-500/50 hover:bg-green-500/10 hover:text-green-500 text-green-500"
              >
                <Check className="mr-2 h-4 w-4" /> Present
              </Button>
            </form>
            <form action={markAbsent} className="flex-1">
              <Button
                variant="outline"
                size="sm"
                className="w-full border-red-500/50 hover:bg-red-500/10 hover:text-red-500 text-red-500"
              >
                <X className="mr-2 h-4 w-4" /> Absent
              </Button>
            </form>
          </div>
        </CardContent>

        <CardFooter className="bg-black/20 p-2 flex justify-end">
          <form action={handleDelete}>
            <Button
              variant="ghost"
              size="icon"
              className="h-6 w-6 text-muted-foreground hover:text-destructive"
              title="Delete subject"
            >
              <Trash2 className="h-4 w-4" />
            </Button>
          </form>
        </CardFooter>
      </Card>
    </motion.div>
  );
}
