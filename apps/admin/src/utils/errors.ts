import { ApiError } from "@/services/http-client";

const FALLBACK = "Something went wrong. Please try again.";

/** A message that is safe to show to the user for any thrown value. */
export function errorMessage(error: unknown): string {
  return error instanceof ApiError || error instanceof Error ? error.message || FALLBACK : FALLBACK;
}

/** Field -> message map from a validation error, or {} for any other error. */
export function fieldErrors(error: unknown): Record<string, string> {
  return error instanceof ApiError ? error.fieldErrors : {};
}
