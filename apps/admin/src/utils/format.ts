export function formatDate(value: string | null | undefined): string {
  if (!value) return "-";
  return new Date(value).toLocaleDateString("en-PK", { day: "numeric", month: "short", year: "numeric" });
}

const HISTORY_LABELS: Record<string, string> = {
  "school.registered": "Registered",
  "school.approve": "Approved",
  "school.reject": "Rejected",
  "school.activate": "Activated",
  "school.deactivate": "Deactivated",
};

/** Human label for an audit action such as `school.approve`. */
export function historyLabel(action: string): string {
  return HISTORY_LABELS[action] ?? action;
}
