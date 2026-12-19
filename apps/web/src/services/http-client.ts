/**
 * The one place that talks HTTP to the ModernSMS API. Requests go to this app's same-origin /api proxy
 * (see next.config.ts); the session is an httpOnly cookie, so no token handling here.
 */

export interface ApiErrorBody {
  message?: string;
  code?: string;
  status?: string;
  errors?: { field: string; message: string }[];
  /** Sent with a taken school address: free alternatives. */
  suggestions?: string[];
}

export class ApiError extends Error {
  constructor(
    public readonly status: number,
    message: string,
    public readonly body: ApiErrorBody = {},
  ) {
    super(message);
  }

  /** Field -> first message, for showing validation errors next to inputs. */
  get fieldErrors(): Record<string, string> {
    const out: Record<string, string> = {};
    for (const e of this.body.errors ?? []) out[e.field] ??= e.message;
    return out;
  }
}

const FALLBACK_MESSAGE = "Something went wrong. Please try again.";
const RATE_LIMIT_MESSAGE = "Too many attempts. Please wait a minute and try again.";

async function request<T>(method: string, path: string, body?: unknown): Promise<T> {
  let res: Response;
  try {
    res = await fetch(`/api${path}`, {
      method,
      headers: body === undefined ? undefined : { "Content-Type": "application/json" },
      body: body === undefined ? undefined : JSON.stringify(body),
      credentials: "same-origin",
      cache: "no-store",
    });
  } catch {
    throw new ApiError(0, "Cannot reach the server. Check your connection and try again.");
  }

  const text = await res.text();
  const data: unknown = text ? JSON.parse(text) : null;
  if (!res.ok) {
    const errorBody = (data ?? {}) as ApiErrorBody;
    const message =
      typeof errorBody.message === "string" && errorBody.message
        ? errorBody.message
        : res.status === 429
          ? RATE_LIMIT_MESSAGE
          : FALLBACK_MESSAGE;
    throw new ApiError(res.status, message, errorBody);
  }
  return data as T;
}

export const http = {
  get: <T>(path: string) => request<T>("GET", path),
  post: <T>(path: string, body: unknown = {}) => request<T>("POST", path, body),
};
