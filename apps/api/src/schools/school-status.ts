/** School onboarding statuses and the Super Admin actions allowed between them. */

export const SCHOOL_STATUSES = ['pending', 'active', 'inactive', 'rejected'] as const;
export type SchoolStatus = (typeof SCHOOL_STATUSES)[number];

export const SCHOOL_ACTIONS = ['approve', 'reject', 'activate', 'deactivate'] as const;
export type SchoolAction = (typeof SCHOOL_ACTIONS)[number];

interface Transition {
  from: readonly SchoolStatus[];
  to: SchoolStatus;
  needsReason: boolean;
  pastTense: string;
}

/** Allowed status transitions. Anything else is refused, so the workflow cannot be skipped. */
export const TRANSITIONS: Record<SchoolAction, Transition> = {
  approve: { from: ['pending', 'rejected'], to: 'active', needsReason: false, pastTense: 'approved' },
  reject: { from: ['pending'], to: 'rejected', needsReason: true, pastTense: 'rejected' },
  deactivate: { from: ['active'], to: 'inactive', needsReason: true, pastTense: 'deactivated' },
  activate: { from: ['inactive'], to: 'active', needsReason: false, pastTense: 'activated' },
};

/** Statuses whose reason is shown to the school itself. */
export const REASON_VISIBLE_TO_SCHOOL: readonly string[] = ['rejected', 'inactive'];
