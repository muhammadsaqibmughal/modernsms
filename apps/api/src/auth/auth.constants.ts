/**
 * Super Admins and schools use different apps (admin.modernsms.org vs the school app), so they get separate
 * cookies and tokens with different audiences: an admin token is never accepted on school routes and vice versa.
 */
export const SESSION = {
  admin: { cookie: 'msms_admin_session', audience: 'modernsms-admin', strategy: 'admin-jwt' },
  school: { cookie: 'msms_school_session', audience: 'modernsms-school', strategy: 'school-jwt' },
} as const;

export const SESSION_TTL_MS = 8 * 60 * 60 * 1000;

export const SUPER_ADMIN_ROLE = 'super_admin';

export const BCRYPT_COST = 12;

/** Failed sign-ins before an account is locked, and for how long. */
export const LOCKOUT = { maxFailures: 5, minutes: 15 } as const;

export const AUTH_MESSAGES = {
  invalidLogin: 'Incorrect email or password.',
  locked: `Too many attempts. Try again in ${LOCKOUT.minutes} minutes.`,
  sessionEnded: 'Your session has ended. Please sign in again.',
} as const;
