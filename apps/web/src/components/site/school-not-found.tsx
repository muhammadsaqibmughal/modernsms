"use client";

import { SearchX } from "lucide-react";
import { buttonVariants } from "@/components/ui/button";
import { Card, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Brand } from "@/components/common/brand";
import { mainSiteUrl, schoolHostname } from "@/utils/school-address";

/** Shown on an address no school uses. */
export function SchoolNotFound({ address }: { address: string }) {
  return (
    <main className="grid flex-1 place-items-center p-4">
      <div className="w-full max-w-sm space-y-6">
        <Brand className="w-full justify-center text-lg" />
        <Card className="text-center">
          <CardHeader className="justify-items-center gap-3">
            <span className="grid size-12 place-items-center rounded-full bg-muted">
              <SearchX className="size-6 text-muted-foreground" />
            </span>
            <CardTitle>School not found</CardTitle>
            <CardDescription>
              No school uses <span className="font-medium text-foreground">{address ? schoolHostname(address) : "this address"}</span>.
              Check the spelling, or find your school by its address.
            </CardDescription>
            <a href={mainSiteUrl("/login")} className={buttonVariants({ className: "mt-2" })}>
              Find your school
            </a>
          </CardHeader>
        </Card>
      </div>
    </main>
  );
}
