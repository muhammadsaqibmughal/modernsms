import { ROOT_DOMAIN } from "@/config/site";

/** Same rule as the API: 3-30 lowercase letters, no digits, spaces or symbols. */
export const ADDRESS_PATTERN = /^[a-z]{3,30}$/;
export const ADDRESS_MAX_LENGTH = 30;
export const ADDRESS_FORMAT_MESSAGE = "Use 3 to 30 letters only (a-z). No numbers, spaces or symbols.";

/** What the user typed, kept to letters only: "Bright Future 2" -> "brightfuture". */
export function cleanAddress(text: string): string {
  return text.toLowerCase().replace(/[^a-z]/g, "").slice(0, ADDRESS_MAX_LENGTH);
}

/** brightfuture -> brightfuture.modernsms.org */
export function schoolHostname(address: string): string {
  return `${address}.${ROOT_DOMAIN}`;
}

/** Full link to a page on a school's address, using the current protocol (browser only). */
export function schoolUrl(address: string, path = "/login"): string {
  return `${window.location.protocol}//${schoolHostname(address)}${path}`;
}

/** Full link to a page on the main site (browser only). */
export function mainSiteUrl(path = "/"): string {
  return `${window.location.protocol}//${ROOT_DOMAIN}${path}`;
}

/**
 * The school address in a host name, "" for the main site (the root domain or www), or null for a host that is not
 * ours at all (e.g. an IP address), which is treated as the main site.
 */
export function addressFromHost(host: string, rootDomain = ROOT_DOMAIN): string | null {
  const h = host.toLowerCase();
  if (h === rootDomain || h === `www.${rootDomain}`) return "";
  if (!h.endsWith(`.${rootDomain}`)) return null;
  return h.slice(0, -(rootDomain.length + 1));
}
