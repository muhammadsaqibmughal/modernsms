import { CheckCircle2, Circle } from "lucide-react";
import type { Onboarding } from "@/types/school";

/** Compact bar with "n/total" for tables. */
export function OnboardingBar({ onboarding }: { onboarding: Onboarding }) {
  const pct = Math.round((onboarding.completed / onboarding.total) * 100);
  return (
    <div className="flex min-w-28 items-center gap-2">
      <div
        className="h-1.5 w-16 overflow-hidden rounded-full bg-muted"
        role="progressbar"
        aria-valuenow={pct}
        aria-valuemin={0}
        aria-valuemax={100}
      >
        <div className="h-full rounded-full bg-primary" style={{ width: `${pct}%` }} />
      </div>
      <span className="text-xs text-muted-foreground tabular-nums">
        {onboarding.completed}/{onboarding.total}
      </span>
    </div>
  );
}

/** Checklist of onboarding steps. */
export function OnboardingSteps({ onboarding }: { onboarding: Onboarding }) {
  return (
    <ol className="space-y-2">
      {onboarding.steps.map((step) => (
        <li key={step.key} className="flex items-center gap-2 text-sm">
          {step.done ? (
            <CheckCircle2 className="size-4 text-emerald-600" />
          ) : (
            <Circle className="size-4 text-muted-foreground" />
          )}
          <span className={step.done ? "" : "text-muted-foreground"}>{step.label}</span>
        </li>
      ))}
    </ol>
  );
}
