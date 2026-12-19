"use client";

import { CheckCircle2 } from "lucide-react";
import { buttonVariants } from "@/components/ui/button";
import { CardContent, CardFooter } from "@/components/ui/card";
import type { RegisteredSchool } from "@/types/auth";
import { schoolHostname, schoolUrl } from "@/utils/school-address";
import { AuthCard } from "./auth-card";

/** After registering: the school's own address, where it signs in from now on. */
export function RegistrationComplete({ school }: { school: RegisteredSchool }) {
  return (
    <AuthCard
      title="Registration submitted"
      description="Our team will review your application. Sign in at your school's address to check its status."
    >
      <CardContent className="grid gap-4">
        <div className="flex items-start gap-3 rounded-lg bg-muted p-4">
          <CheckCircle2 className="mt-0.5 size-5 shrink-0 text-emerald-600" />
          <div className="space-y-1 text-sm">
            <p className="text-muted-foreground">Your school&apos;s address</p>
            <p className="font-medium break-all">{schoolHostname(school.address)}</p>
            <p className="text-muted-foreground">
              School ID <span className="font-mono font-medium text-foreground">{school.schoolCode}</span>
            </p>
          </div>
        </div>
        <p className="text-sm text-muted-foreground">Bookmark it. You can also reach it any time by entering your address on our home page.</p>
      </CardContent>
      <CardFooter className="mt-6">
        <a href={schoolUrl(school.address)} className={buttonVariants({ className: "w-full" })}>
          Go to my school&apos;s sign-in
        </a>
      </CardFooter>
    </AuthCard>
  );
}
