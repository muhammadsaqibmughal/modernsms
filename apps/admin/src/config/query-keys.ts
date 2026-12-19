import type { SchoolFilter } from "@/types/school";

/** TanStack Query keys, in one place so invalidation stays consistent. */
export const queryKeys = {
  me: ["me"] as const,
  schools: {
    all: ["schools"] as const,
    summary: ["schools", "summary"] as const,
    list: (status: SchoolFilter, search: string) => ["schools", "list", status, search] as const,
    detail: (id: string) => ["schools", "detail", id] as const,
  },
};
