"use client";

import { useState } from "react";
import type { SchoolFilter } from "@/types/school";
import { PendingRequests } from "./pending-requests";
import { type PendingAction, SchoolActionDialog } from "./school-action-dialog";
import { SchoolDetailDialog } from "./school-detail-dialog";
import { SchoolsTable } from "./schools-table";
import { SummaryCards } from "./summary-cards";

/** The Super Admin dashboard: counts, approval queue, all schools, and the action/detail dialogs. */
export function SchoolsDashboard() {
  const [filter, setFilter] = useState<SchoolFilter>("all");
  const [pendingAction, setPendingAction] = useState<PendingAction | null>(null);
  const [detailId, setDetailId] = useState<string | null>(null);

  const openAction = (school: PendingAction["school"], action: PendingAction["action"]) =>
    setPendingAction({ school, action });

  return (
    <main className="mx-auto w-full max-w-6xl flex-1 space-y-6 p-4 py-8">
      <h1 className="text-2xl font-semibold tracking-tight">Schools</h1>
      <SummaryCards value={filter} onChange={setFilter} />
      <PendingRequests onAction={openAction} onDetails={setDetailId} />
      <SchoolsTable filter={filter} onAction={openAction} onDetails={setDetailId} />

      <SchoolActionDialog value={pendingAction} onClose={() => setPendingAction(null)} />
      <SchoolDetailDialog id={detailId} onClose={() => setDetailId(null)} />
    </main>
  );
}
