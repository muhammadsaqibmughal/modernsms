"use client";

import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { CardContent, CardFooter } from "@/components/ui/card";
import { FormField } from "@/components/common/form-field";
import { ErrorAlert } from "@/components/common/states";
import { ROUTES } from "@/config/routes";
import { useRegisterSchool } from "@/hooks/use-auth";
import { ApiError } from "@/services/http-client";
import { fieldErrors } from "@/utils/errors";
import { readRegisterForm } from "@/utils/register-form";
import { cleanAddress } from "@/utils/school-address";
import { AddressField } from "./address-field";
import { AuthCard } from "./auth-card";
import { RegistrationComplete } from "./registration-complete";

export function RegisterForm() {
  const register = useRegisterSchool();
  const [localErrors, setLocalErrors] = useState<Record<string, string>>({});
  const [schoolName, setSchoolName] = useState("");
  const [city, setCity] = useState("");
  const [address, setAddress] = useState("");
  // the address follows the school name until the user edits it
  const [addressEdited, setAddressEdited] = useState(false);

  const errors = { ...fieldErrors(register.error), ...localErrors };
  const suggestions = register.error instanceof ApiError ? register.error.body.suggestions : undefined;

  if (register.isSuccess) return <RegistrationComplete school={register.data} />;

  function onSchoolNameChange(value: string) {
    setSchoolName(value);
    if (!addressEdited) setAddress(cleanAddress(value));
  }

  function onAddressChange(value: string) {
    setAddress(value);
    setAddressEdited(true);
    setLocalErrors((current) => {
      const rest = { ...current };
      delete rest.slug;
      return rest;
    });
    if (errors.slug) register.reset();
  }

  function onSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const { input, errors: formErrors } = readRegisterForm(new FormData(e.currentTarget));
    setLocalErrors(formErrors);
    if (Object.keys(formErrors).length === 0) register.mutate(input);
  }

  return (
    <AuthCard
      wide
      title="Register your school"
      description="After you register, our team reviews your application. You can sign in at your school's address to check its status."
    >
      <form noValidate onSubmit={onSubmit}>
        <CardContent className="grid gap-4">
          {register.isError && <ErrorAlert error={register.error} />}

          <p className="text-sm font-medium">School details</p>
          <FormField
            id="schoolName"
            label="School name"
            required
            value={schoolName}
            onChange={(e) => onSchoolNameChange(e.target.value)}
            error={errors.schoolName}
          />
          <AddressField
            value={address}
            onChange={onAddressChange}
            schoolName={schoolName}
            city={city}
            submitError={errors.slug}
            submitSuggestions={suggestions}
          />
          <div className="grid gap-4 sm:grid-cols-2">
            <FormField id="city" label="City" required value={city} onChange={(e) => setCity(e.target.value)} error={errors.city} />
            <FormField id="schoolPhone" label="Phone" type="tel" placeholder="0300 1234567" required error={errors.schoolPhone} />
          </div>
          <FormField id="address" label="Address (optional)" error={errors.address} />
          <FormField
            id="estimatedStudents"
            label="Number of students (optional)"
            type="number"
            min={1}
            error={errors.estimatedStudents}
          />

          <p className="pt-2 text-sm font-medium">Your account</p>
          <FormField id="adminName" label="Your name" autoComplete="name" required error={errors.adminName} />
          <FormField
            id="adminEmail"
            label="Email"
            type="email"
            autoComplete="email"
            required
            error={errors.adminEmail}
            hint="You will use this email to sign in."
          />
          <div className="grid gap-4 sm:grid-cols-2">
            <FormField
              id="password"
              label="Password"
              type="password"
              autoComplete="new-password"
              required
              error={errors.password}
              hint="8+ characters, letters and numbers."
            />
            <FormField
              id="confirmPassword"
              label="Confirm password"
              type="password"
              autoComplete="new-password"
              required
              error={errors.confirmPassword}
            />
          </div>
        </CardContent>
        <CardFooter className="mt-6 flex-col gap-3">
          <Button type="submit" className="w-full" disabled={register.isPending}>
            {register.isPending ? "Submitting..." : "Submit registration"}
          </Button>
          <p className="text-sm text-muted-foreground">
            Already registered?{" "}
            <Link href={ROUTES.login} className="font-medium text-foreground underline underline-offset-4">
              Sign in
            </Link>
          </p>
        </CardFooter>
      </form>
    </AuthCard>
  );
}
