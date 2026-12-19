import type { SchoolDashboard, SchoolStatusInfo } from "@/types/school";
import { http } from "./http-client";

export const schoolService = {
  /** Available in every status. */
  status: () => http.get<SchoolStatusInfo>("/school/status"),
  /** Refused by the API (403 SCHOOL_NOT_ACTIVE) unless the school is active. */
  dashboard: () => http.get<SchoolDashboard>("/school/dashboard"),
};
