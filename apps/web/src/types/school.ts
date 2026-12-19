export type SchoolStatus = "pending" | "active" | "inactive" | "rejected";

export interface Onboarding {
  steps: { key: string; label: string; done: boolean }[];
  completed: number;
  total: number;
}

export interface SchoolStatusInfo {
  schoolName: string;
  schoolId: string;
  status: SchoolStatus | string;
  /** Only set for rejected / inactive schools. */
  reason: string | null;
}

export interface SchoolDashboard {
  welcomeName: string;
  school: {
    schoolId: string;
    name: string;
    city: string | null;
    address: string | null;
    email: string | null;
    phone: string | null;
    estimatedStudents: number | null;
    registeredAt: string;
    approvedAt: string | null;
  };
  onboarding: Onboarding;
}
