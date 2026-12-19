"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useRouter } from "next/navigation";
import { useEffect } from "react";
import { queryKeys } from "@/config/query-keys";
import { ROUTES } from "@/config/routes";
import { authService } from "@/services/auth.service";

/**
 * The signed-in Super Admin. Sends the visitor to /login if there is none.
 * (The API enforces access on its own; this only avoids showing a page that would fail.)
 */
export function useAdminSession() {
  const router = useRouter();
  const me = useQuery({ queryKey: queryKeys.me, queryFn: authService.me });
  useEffect(() => {
    if (me.isError) router.replace(ROUTES.login);
  }, [me.isError, router]);
  return { user: me.data, isLoading: me.isPending || me.isError };
}

export function useLogin() {
  const router = useRouter();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: authService.login,
    onSuccess: () => {
      qc.clear();
      router.replace(ROUTES.home);
    },
  });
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
