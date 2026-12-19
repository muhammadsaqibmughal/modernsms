"use client";

import { PageLoader } from "@/components/common/states";
import { TopBar } from "@/components/common/top-bar";
import { SchoolHome } from "@/components/school/school-home";
import { useSchoolSite } from "@/components/site/school-site";
import { useSchoolSession } from "@/hooks/use-auth";

/** The signed-in school's page on its own address: status message or dashboard. */
export function SchoolPage() {
  const { address } = useSchoolSite();
  const { user, isLoading } = useSchoolSession(address);
  if (isLoading || !user) return <PageLoader />;

  return (
    <>
      <TopBar user={user} />
      <main className="mx-auto w-full max-w-3xl flex-1 space-y-6 p-4 py-8">
        <SchoolHome />
      </main>
    </>
  );
}
