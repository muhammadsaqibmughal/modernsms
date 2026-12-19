"use client";

import { Label } from "@/components/ui/label";
import { ROOT_DOMAIN } from "@/config/site";
import { cn } from "@/lib/utils";
import { ADDRESS_MAX_LENGTH, cleanAddress } from "@/utils/school-address";

/**
 * Input for a school web address with the domain shown after it ("brightfuture" + ".modernsms.org").
 * Accepts letters only: anything else is dropped as it is typed.
 */
export function AddressInput({
  id,
  label,
  value,
  onChange,
  invalid,
  children,
}: {
  id: string;
  label: string;
  value: string;
  onChange: (address: string) => void;
  invalid?: boolean;
  /** Status, error or hint shown under the input. */
  children?: React.ReactNode;
}) {
  return (
    <div className="grid gap-1.5">
      <Label htmlFor={id}>{label}</Label>
      <div
        className={cn(
          "flex h-9 items-center overflow-hidden rounded-md border bg-transparent text-sm shadow-xs focus-within:ring-[3px] focus-within:ring-ring/50",
          invalid && "border-destructive focus-within:ring-destructive/20",
        )}
      >
        <input
          id={id}
          name={id}
          value={value}
          onChange={(e) => onChange(cleanAddress(e.target.value))}
          maxLength={ADDRESS_MAX_LENGTH}
          autoCapitalize="none"
          autoCorrect="off"
          spellCheck={false}
          aria-invalid={invalid}
          placeholder="yourschool"
          className="h-full min-w-0 flex-1 bg-transparent px-3 outline-none"
        />
        <span className="shrink-0 border-l bg-muted px-3 leading-9 text-muted-foreground">.{ROOT_DOMAIN}</span>
      </div>
      {children}
    </div>
  );
}
