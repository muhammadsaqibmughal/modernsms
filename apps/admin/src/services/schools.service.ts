import type {
  AdminSchool,
  AdminSchoolDetail,
  ChangeStatusInput,
  SchoolFilter,
  SchoolStatus,
  SchoolSummary,
} from "@/types/school";
import { http } from "./http-client";

export const schoolsService = {
  summary: () => http.get<SchoolSummary>("/admin/schools/summary"),

  list: (status: SchoolFilter, search = "") => {
    const params = new URLSearchParams({ status });
    if (search.trim()) params.set("search", search.trim());
    return http.get<AdminSchool[]>(`/admin/schools?${params}`);
  },

  get: (id: string) => http.get<AdminSchoolDetail>(`/admin/schools/${encodeURIComponent(id)}`),

  changeStatus: ({ id, action, reason }: ChangeStatusInput) =>
    http.post<{ id: string; status: SchoolStatus }>(
      `/admin/schools/${encodeURIComponent(id)}/${action}`,
      reason ? { reason } : {},
    ),
};
