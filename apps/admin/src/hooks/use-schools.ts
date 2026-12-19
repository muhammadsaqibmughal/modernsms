"use client";

import { keepPreviousData, useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { toast } from "sonner";
import { queryKeys } from "@/config/query-keys";
import { SCHOOL_ACTIONS } from "@/config/school-actions";
import { schoolsService } from "@/services/schools.service";
import type { ChangeStatusInput, SchoolFilter } from "@/types/school";
import { errorMessage } from "@/utils/errors";

export function useSchoolSummary() {
  return useQuery({ queryKey: queryKeys.schools.summary, queryFn: schoolsService.summary });
}

export function useSchools(status: SchoolFilter, search = "") {
  return useQuery({
    queryKey: queryKeys.schools.list(status, search),
    queryFn: () => schoolsService.list(status, search),
    placeholderData: keepPreviousData,
  });
}

/** Schools waiting for approval (oldest first). */
export function usePendingSchools() {
  return useSchools("pending");
}

export function useSchoolDetail(id: string | null) {
  return useQuery({
    queryKey: queryKeys.schools.detail(id ?? ""),
    queryFn: () => schoolsService.get(id!),
    enabled: !!id,
  });
}

/** Approve / reject / activate / deactivate. Refreshes every school query and shows a toast either way. */
export function useChangeSchoolStatus(schoolName?: string) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (input: ChangeStatusInput) => schoolsService.changeStatus(input),
    onSuccess: (_, input) => toast.success(`${schoolName ?? "School"} ${SCHOOL_ACTIONS[input.action].pastTense}.`),
    onError: (error) => toast.error(errorMessage(error)),
    onSettled: () => qc.invalidateQueries({ queryKey: queryKeys.schools.all }),
  });
}
