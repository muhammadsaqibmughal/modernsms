import type { SchoolAction, SchoolFilter } from "@/types/school";

interface ActionConfig {
  title: string;
  button: string;
  pastTense: string;
  needsReason: boolean;
  destructive: boolean;
  /** Shown in the confirmation dialog. */
  effect: string;
}

export const SCHOOL_ACTIONS: Record<SchoolAction, ActionConfig> = {
  approve: {
    title: "Approve school",
    button: "Approve",
    pastTense: "approved",
    needsReason: false,
    destructive: false,
    effect: "The school will get access to its dashboard immediately.",
  },
  reject: {
    title: "Reject registration",
    button: "Reject",
    pastTense: "rejected",
    needsReason: true,
    destructive: true,
    effect: "The school will see this reason when it signs in.",
  },
  activate: {
    title: "Activate school",
    button: "Activate",
    pastTense: "activated",
    needsReason: false,
    destructive: false,
    effect: "The school will get access to its dashboard again.",
  },
  deactivate: {
    title: "Deactivate school",
    button: "Deactivate",
    pastTense: "deactivated",
    needsReason: true,
    destructive: true,
    effect: "The school loses dashboard access immediately and sees this reason.",
  },
};

/** Which actions each status allows (the API enforces the same rules). */
export const ACTIONS_FOR_STATUS: Record<string, SchoolAction[]> = {
  pending: ["approve", "reject"],
  active: ["deactivate"],
  inactive: ["activate"],
  rejected: ["approve"],
};

export const SCHOOL_FILTERS: { key: SchoolFilter; label: string }[] = [
  { key: "all", label: "All schools" },
  { key: "pending", label: "Pending" },
  { key: "active", label: "Active" },
  { key: "inactive", label: "Inactive" },
  { key: "rejected", label: "Rejected" },
];
