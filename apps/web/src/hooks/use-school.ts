"use client";

import { useQuery } from "@tanstack/react-query";
import { queryKeys, STATUS_REFRESH_MS } from "@/config/query-keys";
import { schoolService } from "@/services/school.service";

export function useSchoolStatus(enabled: boolean) {
  return useQuery({
    queryKey: queryKeys.school.status,
    queryFn: schoolService.status,
    enabled,
    refetchInterval: STATUS_REFRESH_MS,
  });
}

/** Only fetched while the school is active; the API refuses it otherwise. */
export function useSchoolDashboard(enabled: boolean) {
  return useQuery({ queryKey: queryKeys.school.dashboard, queryFn: schoolService.dashboard, enabled });
}
