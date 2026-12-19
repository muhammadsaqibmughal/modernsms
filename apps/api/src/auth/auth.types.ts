/** Who is calling the API. Built from the JWT and re-checked against the database on every request. */
export interface AdminPrincipal {
  kind: 'admin';
  id: string;
  name: string;
  email: string;
}

export interface SchoolPrincipal {
  kind: 'school';
  id: string;
  name: string;
  email: string;
  schoolId: string;
  /** The school's web address (slug); the school app checks it matches the address it is opened on. */
  schoolAddress: string;
}

export type Principal = AdminPrincipal | SchoolPrincipal;

export type SessionKind = Principal['kind'];

export interface JwtPayload {
  sub: string;
  kind: SessionKind;
}

/** Request details recorded with Super Admin sign-in attempts. */
export interface RequestMeta {
  ip?: string;
  userAgent?: string;
}
