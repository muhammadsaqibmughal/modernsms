/** TanStack Query keys, in one place so invalidation stays consistent. */
export const queryKeys = {
  me: ["me"] as const,
  school: {
    status: ["school", "status"] as const,
    dashboard: ["school", "dashboard"] as const,
  },
  address: {
    school: (address: string) => ["address", "school", address] as const,
    check: (address: string, schoolName: string, city: string) => ["address", "check", address, schoolName, city] as const,
  },
};

/** How often the school page re-checks its status (so approval shows up without a reload). */
export const STATUS_REFRESH_MS = 60_000;
