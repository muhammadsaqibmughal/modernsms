import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { OnboardingSteps } from "@/components/common/onboarding-steps";
import { StatusBadge } from "@/components/common/status-badge";
import type { SchoolDashboard } from "@/types/school";
import { formatDate } from "@/utils/format";

/** Welcome message and basic school info for an active school. */
export function ActiveDashboard({ data }: { data: SchoolDashboard }) {
  const s = data.school;
  const fields: [string, React.ReactNode][] = [
    ["School ID", <span key="id" className="font-mono">{s.schoolId}</span>],
    ["City", s.city ?? "-"],
    ["Address", s.address || "-"],
    ["Phone", s.phone ?? "-"],
    ["Email", s.email ?? "-"],
    ["Students (estimated)", s.estimatedStudents ?? "-"],
    ["Registered", formatDate(s.registeredAt)],
    ["Approved", formatDate(s.approvedAt)],
  ];

  return (
    <>
      <div className="space-y-1">
        <h1 className="text-2xl font-semibold tracking-tight">Welcome, {data.welcomeName}</h1>
        <p className="text-muted-foreground">{s.name} is active on ModernSMS.</p>
      </div>
      <Card>
        <CardHeader className="flex flex-row items-center justify-between">
          <CardTitle>School information</CardTitle>
          <StatusBadge status="active" />
        </CardHeader>
        <CardContent>
          <dl className="grid gap-x-6 gap-y-3 sm:grid-cols-2">
            {fields.map(([label, value]) => (
              <div key={label}>
                <dt className="text-xs text-muted-foreground">{label}</dt>
                <dd className="text-sm">{value}</dd>
              </div>
            ))}
          </dl>
        </CardContent>
      </Card>
      <Card>
        <CardHeader>
          <CardTitle>Onboarding</CardTitle>
        </CardHeader>
        <CardContent>
          <OnboardingSteps onboarding={data.onboarding} />
        </CardContent>
      </Card>
    </>
  );
}
