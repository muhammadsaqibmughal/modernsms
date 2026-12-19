import { CheckCircle2, Circle } from "lucide-react";
import type { Onboarding } from "@/types/school";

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
