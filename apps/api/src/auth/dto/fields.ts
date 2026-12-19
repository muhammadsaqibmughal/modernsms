import { z } from 'zod';

/** Reusable field rules for auth DTOs. */

export const emailField = z
  .string()
  .trim()
  .toLowerCase()
  .pipe(z.email('Enter a valid email address.'))
  .pipe(z.string().max(255));

export const newPasswordField = z
  .string()
  .min(8, 'Use at least 8 characters.')
  .max(128)
  .regex(/[A-Za-z]/, 'Include at least one letter.')
  .regex(/[0-9]/, 'Include at least one number.');

export const phoneField = z
  .string()
  .trim()
  .regex(/^\+?[0-9 -]{7,20}$/, 'Enter a valid phone number.');
