import bcrypt from 'bcryptjs';
import { BCRYPT_COST } from '../auth.constants.js';

// Compared against when the account does not exist, so response time does not reveal which e-mails are registered.
const DUMMY_HASH = bcrypt.hashSync('not-a-real-password', BCRYPT_COST);

export function hashPassword(password: string): Promise<string> {
  return bcrypt.hash(password, BCRYPT_COST);
}

/** Checks a password; takes the same time whether or not an account (hash) was found. */
export function verifyPassword(password: string, hash: string | null | undefined): Promise<boolean> {
  return bcrypt.compare(password, hash ?? DUMMY_HASH).then((ok) => ok && !!hash);
}
