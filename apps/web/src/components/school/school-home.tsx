"use client";

import { Card, CardContent } from "@/components/ui/card";
import { PageLoader } from "@/components/common/states";
import { useSchoolDashboard, useSchoolStatus } from "@/hooks/use-school";
import { ActiveDashboard } from "./active-dashboard";
import { StatusMessage } from "./status-message";

/** Chooses what the school sees: the dashboard when active, otherwise its status message. */
export function SchoolHome() {
  const status = useSchoolStatus(true);
  const isActive = status.data?.status === "active";
  const dashboard = useSchoolDashboard(isActive);

  if (status.isPending) return <PageLoader />;
  if (status.isError) {
    return (
      <Card>
        <CardContent className="py-6 text-sm text-destructive">Could not load your school. Please refresh.</CardContent>
      </Card>
    );
  }
  if (!isActive) return <StatusMessage info={status.data} />;
  if (dashboard.isPending) return <PageLoader />;
  // the school was deactivated between the two requests: the API refused the dashboard
  if (dashboard.isError) return <StatusMessage info={{ ...status.data, status: "inactive" }} />;
  return <ActiveDashboard data={dashboard.data} />;
}
