import { type NextRequest, NextResponse } from "next/server";
import { ROUTES } from "@/config/routes";
import { ROOT_DOMAIN, SCHOOL_SITE_PREFIX } from "@/config/site";
import { addressFromHost } from "@/utils/school-address";

/** Pages that exist on a school's own address (rewritten to app/site/*). "/" opens the school page. */
const SCHOOL_PAGES = new Set<string>([ROUTES.login, ROUTES.school]);

/**
 * Routes by host name:
 * - main site (ROOT_DOMAIN, www.): home, registration, "enter your school's address"; app/site/* is not reachable
 * - <address>.ROOT_DOMAIN: that school's /login and /school (an unknown address shows "School not found")
 */
export function proxy(request: NextRequest) {
  const { pathname } = request.nextUrl;
  const address = addressFromHost(request.headers.get("host") ?? "");

  if (!address) {
    const internal = pathname === SCHOOL_SITE_PREFIX || pathname.startsWith(`${SCHOOL_SITE_PREFIX}/`);
    if (internal || pathname === ROUTES.school) return NextResponse.redirect(new URL(ROUTES.login, request.url));
    return NextResponse.next();
  }

  if (pathname === ROUTES.register) return NextResponse.redirect(mainSite(request, ROUTES.register));
  const page = pathname === ROUTES.home ? ROUTES.school : pathname;
  if (!SCHOOL_PAGES.has(page)) return NextResponse.redirect(new URL(ROUTES.home, request.url));
  return NextResponse.rewrite(new URL(`${SCHOOL_SITE_PREFIX}${page}`, request.url));
}

/** A URL on the main site, keeping the protocol the visitor used (Traefik sends x-forwarded-proto). */
function mainSite(request: NextRequest, path: string): URL {
  const proto = request.headers.get("x-forwarded-proto") ?? request.nextUrl.protocol.replace(":", "");
  return new URL(path, `${proto}://${ROOT_DOMAIN}`);
}

export const config = {
  // pages only: not the API proxy, Next.js internals or files such as favicon.ico
  matcher: ["/((?!api/|_next/|.*\\..*).*)"],
};
