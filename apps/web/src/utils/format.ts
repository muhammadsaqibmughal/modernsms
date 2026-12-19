export function formatDate(value: string | null | undefined): string {
  if (!value) return "-";
  return new Date(value).toLocaleDateString("en-PK", { day: "numeric", month: "short", year: "numeric" });
}
