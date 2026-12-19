import { LOCKOUT } from '../auth.constants.js';

export function isLocked(lockedUntil: Date | null | undefined, now = new Date()): boolean {
  return !!lockedUntil && lockedUntil > now;
}

/** Columns to save after a wrong password: count the failure, and lock the account once the limit is reached. */
export function failedLoginUpdate(failedLoginCount: number, now = new Date()) {
  const failed = failedLoginCount + 1;
  if (failed < LOCKOUT.maxFailures) return { failed_login_count: failed };
  return { failed_login_count: 0, locked_until: new Date(now.getTime() + LOCKOUT.minutes * 60_000) };
}

/** Columns to save after a successful sign-in. */
export function successfulLoginUpdate(now = new Date()) {
  return { failed_login_count: 0, locked_until: null, last_login_at: now };
}
