import type { LoginInput, RegisterSchoolInput, RegisteredSchool, SchoolUser } from "@/types/auth";
import { http } from "./http-client";

export const authService = {
  register: (input: RegisterSchoolInput) => http.post<RegisteredSchool>("/auth/school/register", input),
  login: (input: LoginInput) => http.post<{ ok: true }>("/auth/school/login", input),
  logout: () => http.post<{ ok: true }>("/auth/school/logout"),
  me: () => http.get<SchoolUser>("/auth/school/me"),
};
