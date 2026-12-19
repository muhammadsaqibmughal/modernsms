"use client";

import { SCHOOL_FILTERS } from "@/config/school-actions";
import { useSchoolSummary } from "@/hooks/use-schools";
import { cn } from "@/lib/utils";
import type { SchoolFilter } from "@/types/school";

/** Count per status. Clicking a card filters the schools table. */
export function SummaryCards({ value, onChange }: { value: SchoolFilter; onChange: (f: SchoolFilter) => void }) {
  const { data } = useSchoolSummary();
  return (
    <div className="grid grid-cols-2 gap-3 sm:grid-cols-5">
      {SCHOOL_FILTERS.map(({ key, label }) => (
        <button
          key={key}
          type="button"
          onClick={() => onChange(key)}
          aria-pressed={value === key}
          className={cn(
            "rounded-xl border bg-card p-4 text-left transition-colors hover:bg-muted/60",
            value === key && "border-primary ring-1 ring-primary",
          )}
        >
          <div className="text-xs text-muted-foreground">{label}</div>
          <div className="text-2xl font-semibold tabular-nums">{data?.[key === "all" ? "total" : key] ?? "-"}</div>
        </button>
      ))}
    </div>
  );
}
