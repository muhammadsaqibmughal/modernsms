"use client";

import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { usePendingSchools } from "@/hooks/use-schools";
import type { AdminSchool, SchoolAction } from "@/types/school";
import { formatDate } from "@/utils/format";

interface PendingRequestsProps {
  onAction: (school: AdminSchool, action: SchoolAction) => void;
  onDetails: (id: string) => void;
}

/** Schools waiting for approval. Hidden when there are none. */
export function PendingRequests({ onAction, onDetails }: PendingRequestsProps) {
  const { data: pending } = usePendingSchools();
  if (!pending?.length) return null;

  return (
    <Card className="border-amber-300">
      <CardHeader>
        <CardTitle>Waiting for approval ({pending.length})</CardTitle>
      </CardHeader>
      <CardContent className="divide-y">
        {pending.map((school) => (
          <div key={school.id} className="flex flex-wrap items-center justify-between gap-3 py-3 first:pt-0 last:pb-0">
            <div className="min-w-0">
              <div className="font-medium">{school.name}</div>
              <div className="text-sm text-muted-foreground">
                {school.schoolId} · {school.city ?? "-"} · {school.admin?.name ?? "-"} (
                {school.admin?.email ?? school.email}) · registered {formatDate(school.registeredAt)}
              </div>
            </div>
            <div className="flex gap-2">
              <Button size="sm" variant="ghost" onClick={() => onDetails(school.id)}>
                Details
              </Button>
              <Button size="sm" variant="outline" onClick={() => onAction(school, "reject")}>
                Reject
              </Button>
              <Button size="sm" onClick={() => onAction(school, "approve")}>
                Approve
              </Button>
            </div>
          </div>
        ))}
      </CardContent>
    </Card>
  );
}
