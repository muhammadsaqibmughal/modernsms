import { Ban, Clock, type LucideIcon, XCircle } from "lucide-react";

/** What a school sees while it has no dashboard access. */
export const STATUS_MESSAGES: Record<string, { icon: LucideIcon; title: string; text: string }> = {
  pending: {
    icon: Clock,
    title: "Registration pending",
    text: "Your school registration is pending approval. Please wait for the Super Admin to review your application.",
  },
  inactive: {
    icon: Ban,
    title: "Account inactive",
    text: "Your school account is currently inactive. Please contact the administrator for assistance.",
  },
  rejected: {
    icon: XCircle,
    title: "Registration not approved",
    text: "Your school registration was not approved. Please contact the administrator for assistance.",
  },
};

export const DEFAULT_STATUS_MESSAGE = STATUS_MESSAGES.inactive;
