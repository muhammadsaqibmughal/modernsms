"use client";

import { Button } from "@/components/ui/button";
import { CardContent, CardFooter } from "@/components/ui/card";
import { FormField } from "@/components/common/form-field";
import { ErrorAlert } from "@/components/common/states";
import { useSchoolSite } from "@/components/site/school-site";
import { useLogin } from "@/hooks/use-auth";
import { fieldErrors } from "@/utils/errors";
import { mainSiteUrl, schoolHostname } from "@/utils/school-address";
import { AuthCard } from "./auth-card";

/** Sign-in page of one school, on that school's own address. */
export function LoginForm() {
  const school = useSchoolSite();
  const login = useLogin();
  const errors = fieldErrors(login.error);
  const showAlert = login.isError && Object.keys(errors).length === 0;

  function onSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const form = new FormData(e.currentTarget);
    login.mutate({
      email: String(form.get("email")),
      password: String(form.get("password")),
      schoolAddress: school.address,
    });
  }

  return (
    <AuthCard title={`Sign in to ${school.schoolName}`} description={schoolHostname(school.address)}>
      <form onSubmit={onSubmit}>
        <CardContent className="grid gap-4">
          {showAlert && <ErrorAlert error={login.error} />}
          <FormField id="email" label="Email" type="email" autoComplete="email" required error={errors.email} />
          <FormField
            id="password"
            label="Password"
            type="password"
            autoComplete="current-password"
            required
            error={errors.password}
          />
        </CardContent>
        <CardFooter className="mt-6 flex-col gap-3">
          <Button type="submit" className="w-full" disabled={login.isPending}>
            {login.isPending ? "Signing in..." : "Sign in"}
          </Button>
          <p className="text-sm text-muted-foreground">
            Not your school?{" "}
            <a href={mainSiteUrl("/login")} className="font-medium text-foreground underline underline-offset-4">
              Find your school
            </a>
          </p>
        </CardFooter>
      </form>
    </AuthCard>
  );
}
