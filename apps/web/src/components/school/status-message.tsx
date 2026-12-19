import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { DEFAULT_STATUS_MESSAGE, STATUS_MESSAGES } from "@/config/status-messages";
import type { SchoolStatusInfo } from "@/types/school";

/** Shown instead of the dashboard while the school is pending, inactive or rejected. */
export function StatusMessage({ info }: { info: SchoolStatusInfo }) {
  const message = STATUS_MESSAGES[info.status] ?? DEFAULT_STATUS_MESSAGE;
  const Icon = message.icon;
  return (
    <Card className="text-center">
      <CardHeader className="items-center justify-items-center gap-3">
        <span className="grid size-12 place-items-center rounded-full bg-muted">
          <Icon className="size-6 text-muted-foreground" />
        </span>
        <CardTitle className="text-xl">{message.title}</CardTitle>
        <CardDescription className="max-w-md text-base">{message.text}</CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        {info.reason && (
          <p className="mx-auto max-w-md rounded-lg bg-muted px-4 py-3 text-sm">
            <span className="font-medium">Reason: </span>
            {info.reason}
          </p>
        )}
        <p className="text-sm text-muted-foreground">
          {info.schoolName} · School ID <span className="font-mono font-medium text-foreground">{info.schoolId}</span>
        </p>
      </CardContent>
    </Card>
  );
}
