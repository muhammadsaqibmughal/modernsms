"use client";

import { PageLoader } from "@/components/common/states";
import { TopBar } from "@/components/common/top-bar";
import { SchoolsDashboard } from "@/components/schools/schools-dashboard";
import { useAdminSession } from "@/hooks/use-auth";

export default function AdminHomePage() {
  const { user, isLoading } = useAdminSession();
  if (isLoading || !user) return <PageLoader />;

  return (
    <>
      <TopBar user={user} />
      <SchoolsDashboard />
    </>
  );
}
