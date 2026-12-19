"use client";

import { CheckCircle2, Loader2 } from "lucide-react";
import { AddressInput } from "@/components/site/address-input";
import { useAddressCheck } from "@/hooks/use-school-address";
import { ADDRESS_PATTERN, schoolHostname } from "@/utils/school-address";

/**
 * Registration's school address: checked while typing; if it cannot be used, letters-only suggestions (built from
 * the school's name and city) can be picked with one click.
 */
export function AddressField({
  value,
  onChange,
  schoolName,
  city,
  submitError,
  submitSuggestions = [],
}: {
  value: string;
  onChange: (address: string) => void;
  schoolName: string;
  city: string;
  /** Error from submitting the form (e.g. taken in the meantime). */
  submitError?: string;
  submitSuggestions?: string[];
}) {
  const { result, isChecking } = useAddressCheck(value, schoolName, city);
  const tooShort = value.length > 0 && !ADDRESS_PATTERN.test(value);
  const error = submitError ?? (result && !result.available ? result.message : undefined);
  const suggestions = result && !result.available ? result.suggestions : submitError ? submitSuggestions : [];

  return (
    <AddressInput id="slug" label="School web address" value={value} onChange={onChange} invalid={!!error}>
      {error ? (
        <p className="text-xs text-destructive">{error}</p>
      ) : isChecking ? (
        <p className="flex items-center gap-1 text-xs text-muted-foreground">
          <Loader2 className="size-3 animate-spin" /> Checking...
        </p>
      ) : result?.available ? (
        <p className="flex items-center gap-1 text-xs text-emerald-700">
          <CheckCircle2 className="size-3" /> {schoolHostname(value)} is available.
        </p>
      ) : (
        <p className="text-xs text-muted-foreground">
          {tooShort ? "At least 3 letters." : "Letters only. Your school will sign in at this address."}
        </p>
      )}
      {suggestions.length > 0 && (
        <div className="flex flex-wrap items-center gap-1.5 pt-1">
          <span className="text-xs text-muted-foreground">Available:</span>
          {suggestions.map((s) => (
            <button
              key={s}
              type="button"
              onClick={() => onChange(s)}
              className="rounded-full border px-2.5 py-0.5 text-xs hover:bg-muted"
            >
              {s}
            </button>
          ))}
        </div>
      )}
    </AddressInput>
  );
}
