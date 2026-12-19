import type { Prisma } from '../generated/prisma/client.js';
import { REASON_VISIBLE_TO_SCHOOL } from './school-status.js';

/** Database selects and the API response shapes built from them. */

export interface OnboardingStep {
  key: 'registered' | 'approved' | 'activated' | 'setup';
  label: string;
  done: boolean;
}

export interface Onboarding {
  steps: OnboardingStep[];
  completed: number;
  total: number;
}

/** Onboarding progress: registered -> approved by Super Admin -> active -> school setup completed (later step). */
export function toOnboarding(s: { status: string; approved_at: Date | null; onboarding_status: string }): Onboarding {
  const steps: OnboardingStep[] = [
    { key: 'registered', label: 'Registered', done: true },
    { key: 'approved', label: 'Approved by Super Admin', done: !!s.approved_at },
    { key: 'activated', label: 'Dashboard access active', done: s.status === 'active' },
    { key: 'setup', label: 'School setup completed', done: s.onboarding_status === 'completed' },
  ];
  return { steps, completed: steps.filter((x) => x.done).length, total: steps.length };
}

// ---- Super Admin views -------------------------------------------------------------------------

export const adminSchoolSelect = {
  id: true,
  tenant_code: true,
  school_name: true,
  slug: true,
  city: true,
  address: true,
  contact_email: true,
  contact_phone: true,
  estimated_students: true,
  status: true,
  status_reason: true,
  status_changed_at: true,
  approved_at: true,
  onboarding_status: true,
  created_at: true,
  school_accounts: { select: { name: true, email: true, last_login_at: true } },
} satisfies Prisma.schoolsSelect;

export type AdminSchoolRow = Prisma.schoolsGetPayload<{ select: typeof adminSchoolSelect }>;

export function toAdminSchoolView(s: AdminSchoolRow) {
  return {
    id: s.id,
    schoolId: s.tenant_code,
    name: s.school_name,
    /** Web address: <webAddress>.modernsms.org */
    webAddress: s.slug,
    city: s.city,
    address: s.address,
    email: s.contact_email,
    phone: s.contact_phone,
    estimatedStudents: s.estimated_students,
    status: s.status,
    statusReason: s.status_reason,
    statusChangedAt: s.status_changed_at,
    approvedAt: s.approved_at,
    registeredAt: s.created_at,
    admin: s.school_accounts
      ? { name: s.school_accounts.name, email: s.school_accounts.email, lastLoginAt: s.school_accounts.last_login_at }
      : null,
    onboarding: toOnboarding(s),
  };
}

export const schoolHistorySelect = {
  action: true,
  created_at: true,
  metadata: true,
  admins: { select: { name: true } },
} satisfies Prisma.audit_logsSelect;

export type SchoolHistoryRow = Prisma.audit_logsGetPayload<{ select: typeof schoolHistorySelect }>;

export function toHistoryItem(h: SchoolHistoryRow) {
  return {
    action: h.action,
    at: h.created_at,
    by: h.admins?.name ?? null,
    reason: (h.metadata as { reason?: string } | null)?.reason ?? null,
  };
}

// ---- School views ------------------------------------------------------------------------------

export const schoolStatusSelect = {
  school_name: true,
  tenant_code: true,
  status: true,
  status_reason: true,
} satisfies Prisma.schoolsSelect;

export function toSchoolStatusView(s: Prisma.schoolsGetPayload<{ select: typeof schoolStatusSelect }>) {
  return {
    schoolName: s.school_name,
    schoolId: s.tenant_code,
    status: s.status,
    reason: REASON_VISIBLE_TO_SCHOOL.includes(s.status) ? s.status_reason : null,
  };
}

export const schoolDashboardSelect = {
  tenant_code: true,
  school_name: true,
  city: true,
  address: true,
  contact_email: true,
  contact_phone: true,
  estimated_students: true,
  status: true,
  approved_at: true,
  onboarding_status: true,
  created_at: true,
} satisfies Prisma.schoolsSelect;

export function toSchoolDashboardView(
  s: Prisma.schoolsGetPayload<{ select: typeof schoolDashboardSelect }>,
  welcomeName: string,
) {
  return {
    welcomeName,
    school: {
      schoolId: s.tenant_code,
      name: s.school_name,
      city: s.city,
      address: s.address,
      email: s.contact_email,
      phone: s.contact_phone,
      estimatedStudents: s.estimated_students,
      registeredAt: s.created_at,
      approvedAt: s.approved_at,
    },
    onboarding: toOnboarding(s),
  };
}
