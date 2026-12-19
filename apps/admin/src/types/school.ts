export type SchoolStatus = "pending" | "active" | "inactive" | "rejected";
export type SchoolAction = "approve" | "reject" | "activate" | "deactivate";
export type SchoolFilter = SchoolStatus | "all";

export interface Onboarding {
  steps: { key: string; label: string; done: boolean }[];
  completed: number;
  total: number;
}

export interface AdminSchool {
  id: string;
  schoolId: string;
  /** Web address: <webAddress>.<SCHOOL_ROOT_DOMAIN> */
  webAddress: string;
  name: string;
  city: string | null;
  address: string | null;
  email: string | null;
  phone: string | null;
  estimatedStudents: number | null;
  status: SchoolStatus;
  statusReason: string | null;
  statusChangedAt: string | null;
  approvedAt: string | null;
  registeredAt: string;
  admin: { name: string; email: string; lastLoginAt: string | null } | null;
  onboarding: Onboarding;
}

export interface SchoolHistoryItem {
  action: string;
  at: string;
  by: string | null;
  reason: string | null;
}

export interface AdminSchoolDetail extends AdminSchool {
  history: SchoolHistoryItem[];
}

export type SchoolSummary = Record<SchoolStatus | "total", number>;

export interface ChangeStatusInput {
  id: string;
  action: SchoolAction;
  reason?: string;
}
