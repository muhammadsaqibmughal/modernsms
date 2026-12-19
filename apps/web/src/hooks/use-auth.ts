"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useRouter } from "next/navigation";
import { useEffect } from "react";
import { queryKeys } from "@/config/query-keys";
import { ROUTES } from "@/config/routes";
import { authService } from "@/services/auth.service";

/**
 * The signed-in account of the school at `address`. Sends the visitor to this school's /login if there is none, or
 * if the session belongs to another school. (The API enforces access on its own; this only avoids showing a page
 * that would fail.)
 */
export function useSchoolSession(address: string) {
  const router = useRouter();
  const me = useQuery({ queryKey: queryKeys.me, queryFn: authService.me });
  const wrongSchool = !!me.data && me.data.schoolAddress !== address;
  useEffect(() => {
    if (me.isError || wrongSchool) router.replace(ROUTES.login);
  }, [me.isError, wrongSchool, router]);
  return { user: wrongSchool ? undefined : me.data, isLoading: me.isPending || me.isError || wrongSchool };
}

export function useLogin() {
  const router = useRouter();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: authService.login,
    onSuccess: () => {
      qc.clear();
      router.replace(ROUTES.school);
    },
  });
}

/** Registration does not sign in: the school signs in on its own address afterwards. */
export function useRegisterSchool() {
  return useMutation({ mutationFn: authService.register });
}

export function useLogout() {
  const router = useRouter();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: authService.logout,
    onSettled: () => {
      qc.clear();
      router.replace(ROUTES.login);
    },
  });
}
