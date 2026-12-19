/**
 * Schools live at <address>.<ROOT_DOMAIN>: brightfuture.modernsms.org in production, brightfuture.localhost:3000 in
 * development (browsers send *.localhost to this computer, so no DNS setup is needed).
 * ROOT_DOMAIN itself (and www.) is the main site: home, registration and the "enter your school's address" screen.
 */
export const ROOT_DOMAIN = (process.env.NEXT_PUBLIC_ROOT_DOMAIN ?? "localhost:3000").toLowerCase();

/** Internal folder the proxy rewrites a school's own pages to (app/site/*). Never reachable on the main site. */
export const SCHOOL_SITE_PREFIX = "/site";
