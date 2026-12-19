import type { AdminUser, LoginInput } from "@/types/auth";
import { http } from "./http-client";

export const authService = {
  login: (input: LoginInput) => http.post<{ ok: true }>("/auth/admin/login", input),
  logout: () => http.post<{ ok: true }>("/auth/admin/logout"),
  me: () => http.get<AdminUser>("/auth/admin/me"),
};
