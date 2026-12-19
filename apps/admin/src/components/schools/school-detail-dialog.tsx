"use client";

import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { OnboardingSteps } from "@/components/common/onboarding-progress";
import { ErrorState } from "@/components/common/states";
import { StatusBadge } from "@/components/common/status-badge";
import { useSchoolDetail } from "@/hooks/use-schools";
import type { AdminSchoolDetail } from "@/types/school";
import { formatDate, historyLabel } from "@/utils/format";
import { SCHOOL_ROOT_DOMAIN } from "@/config/site";

/** Read-only details of one school: info, onboarding progress and status history. */
export function SchoolDetailDialog({ id, onClose }: { id: string | null; onClose: () => void }) {
  const detail = useSchoolDetail(id);
  if (!id) return null;
  const school = detail.data;

  return (
    <Dialog open onOpenChange={(open) => !open && onClose()}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>{school?.name ?? "School"}</DialogTitle>
          <DialogDescription>{school ? `School ID ${school.schoolId}` : "Loading..."}</DialogDescription>
        </DialogHeader>
        {detail.isError && <ErrorState error={detail.error} />}
        {school && <SchoolDetails school={school} />}
      </DialogContent>
    </Dialog>
  );
}

function SchoolDetails({ school }: { school: AdminSchoolDetail }) {
  const fields: [string, React.ReactNode][] = [
    ["Web address", `${school.webAddress}.${SCHOOL_ROOT_DOMAIN}`],
    ["City", school.city],
    ["Phone", school.phone],
    ["Address", school.address],
    ["Students (estimated)", school.estimatedStudents],
    ["Contact person", school.admin?.name],
    ["Login email", school.admin?.email],
    ["Registered", formatDate(school.registeredAt)],
    ["Approved", formatDate(school.approvedAt)],
    ["Last sign in", formatDate(school.admin?.lastLoginAt)],
  ];

  return (
    <div className="space-y-5 text-sm">
      <div className="flex items-center gap-2">
        <StatusBadge status={school.status} />
        {school.statusReason && <span className="text-muted-foreground">Reason: {school.statusReason}</span>}
      </div>
      <dl className="grid grid-cols-2 gap-x-4 gap-y-3">
        {fields.map(([label, value]) => (
          <div key={label}>
            <dt className="text-xs text-muted-foreground">{label}</dt>
            <dd className="break-words">{value || "-"}</dd>
          </div>
        ))}
      </dl>
      <div>
        <p className="mb-2 font-medium">Onboarding progress</p>
        <OnboardingSteps onboarding={school.onboarding} />
      </div>
      {school.history.length > 0 && (
        <div>
          <p className="mb-2 font-medium">History</p>
          <ul className="space-y-1.5 text-muted-foreground">
            {school.history.map((item, i) => (
              <li key={i}>
                {formatDate(item.at)} · {historyLabel(item.action)}
                {item.by ? ` by ${item.by}` : ""}
                {item.reason ? ` (${item.reason})` : ""}
              </li>
            ))}
          </ul>
        </div>
      )}
    </div>
  );
}
