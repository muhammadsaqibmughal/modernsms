"use client";

import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { CardContent, CardFooter } from "@/components/ui/card";
import { AuthCard } from "@/components/auth/auth-card";
import { ROUTES } from "@/config/routes";
import { useGoToSchool } from "@/hooks/use-school-address";
import { errorMessage } from "@/utils/errors";
import { ADDRESS_FORMAT_MESSAGE, ADDRESS_PATTERN } from "@/utils/school-address";
import { AddressInput } from "./address-input";

/** Main site sign-in: the school enters its address and is sent to its own sign-in page. */
export function FindSchoolForm() {
  const goToSchool = useGoToSchool();
  const [address, setAddress] = useState("");
  const [formatError, setFormatError] = useState("");
  const error = formatError || (goToSchool.isError ? errorMessage(goToSchool.error) : "");

  function onSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const invalid = !ADDRESS_PATTERN.test(address);
    setFormatError(invalid ? ADDRESS_FORMAT_MESSAGE : "");
    if (!invalid) goToSchool.mutate(address);
  }

  function onChange(value: string) {
    setAddress(value);
    setFormatError("");
    goToSchool.reset();
  }

  const busy = goToSchool.isPending || goToSchool.isSuccess;
  return (
    <AuthCard title="Sign in to your school" description="Enter your school's web address, the one you chose when you registered.">
      <form noValidate onSubmit={onSubmit}>
        <CardContent className="grid gap-4">
          <AddressInput id="address" label="School address" value={address} onChange={onChange} invalid={!!error}>
            {error ? (
              <p className="text-xs text-destructive">{error}</p>
            ) : (
              <p className="text-xs text-muted-foreground">Letters only, for example brightfuture.</p>
            )}
          </AddressInput>
        </CardContent>
        <CardFooter className="mt-6 flex-col gap-3">
          <Button type="submit" className="w-full" disabled={busy}>
            {busy ? "Opening your school..." : "Continue"}
          </Button>
          <p className="text-sm text-muted-foreground">
            New school?{" "}
            <Link href={ROUTES.register} className="font-medium text-foreground underline underline-offset-4">
              Register here
            </Link>
          </p>
        </CardFooter>
      </form>
    </AuthCard>
  );
}
