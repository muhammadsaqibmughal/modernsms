"use client";

import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { Brand } from "@/components/common/brand";
import { FormField } from "@/components/common/form-field";
import { ErrorAlert } from "@/components/common/states";
import { useLogin } from "@/hooks/use-auth";
import { fieldErrors } from "@/utils/errors";

export function LoginForm() {
  const login = useLogin();
  const errors = fieldErrors(login.error);
  const showAlert = login.isError && Object.keys(errors).length === 0;

  function onSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const form = new FormData(e.currentTarget);
    login.mutate({ email: String(form.get("email")), password: String(form.get("password")) });
  }

  return (
    <main className="grid flex-1 place-items-center p-4">
      <div className="w-full max-w-sm space-y-6">
        <div className="flex justify-center text-lg">
          <Brand />
        </div>
        <Card>
          <CardHeader>
            <CardTitle>Super Admin sign in</CardTitle>
            <CardDescription>For ModernSMS platform staff only.</CardDescription>
          </CardHeader>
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
            <CardFooter className="mt-6">
              <Button type="submit" className="w-full" disabled={login.isPending}>
                {login.isPending ? "Signing in..." : "Sign in"}
              </Button>
            </CardFooter>
          </form>
        </Card>
      </div>
    </main>
  );
}
