/**
 * School web addresses: `brightfuture` -> brightfuture.modernsms.org.
 * An address is 3-30 lowercase letters only: no digits, hyphens, spaces or symbols (also enforced by ck_schools_slug).
 */
export const SCHOOL_ADDRESS_PATTERN = /^[a-z]{3,30}$/;

export const ADDRESS_MESSAGES = {
  format: 'Use 3 to 30 letters only (a-z). No numbers, spaces or symbols.',
  reserved: 'This address is reserved. Please choose another.',
  taken: 'This address is already taken. Please choose another.',
} as const;

/** Names used by the platform itself (or likely to be later); no school can take them. */
const RESERVED = new Set([
  'www', 'admin', 'administrator', 'api', 'app', 'apps', 'mail', 'email', 'smtp', 'imap', 'pop', 'ftp', 'help',
  'support', 'status', 'docs', 'blog', 'news', 'billing', 'payments', 'pay', 'invoice', 'dashboard', 'login', 'logout',
  'signin', 'signup', 'register', 'account', 'accounts', 'auth', 'sso', 'oauth', 'static', 'assets', 'cdn', 'media',
  'files', 'uploads', 'images', 'dev', 'test', 'testing', 'staging', 'stage', 'demo', 'preview', 'sandbox', 'beta',
  'modernsms', 'sms', 'school', 'schools', 'root', 'system', 'portal', 'secure', 'web', 'webmail', 'host', 'server',
  'proxy', 'traefik', 'grafana', 'metrics', 'monitor', 'internal', 'owner', 'superadmin', 'about', 'contact', 'terms',
  'privacy', 'legal', 'security', 'mobile', 'android', 'ios', 'download', 'downloads', 'find', 'search',
]);

/** Generic words dropped when building the short form of a school name ("Green Valley Public School" -> "greenvalley"). */
const GENERIC_WORDS = new Set([
  'the', 'of', 'and', 'school', 'schools', 'public', 'private', 'high', 'higher', 'secondary', 'primary', 'elementary',
  'academy', 'college', 'institute', 'system', 'campus', 'model', 'grammar', 'english', 'medium', 'boys', 'girls',
]);

export function isReservedAddress(address: string): boolean {
  return RESERVED.has(address);
}

/** Why `address` cannot be used (format or reserved), or null if it is a valid address. Does not check if taken. */
export function addressProblem(address: string): string | null {
  if (!SCHOOL_ADDRESS_PATTERN.test(address)) return ADDRESS_MESSAGES.format;
  if (isReservedAddress(address)) return ADDRESS_MESSAGES.reserved;
  return null;
}

/** Lowercase letter-only words of a name: "Al-Huda School No. 2" -> ["alhuda", "school", "no"]. */
function letterWords(text: string | undefined): string[] {
  return (text ?? '')
    .toLowerCase()
    .normalize('NFKD')
    .split(/\s+/)
    .map((w) => w.replace(/[^a-z]/g, ''))
    .filter(Boolean);
}

/** The address a school name naturally gives: its words joined, without generic ones if anything is left. */
export function addressFromName(schoolName: string): string {
  const words = letterWords(schoolName);
  const core = words.filter((w) => !GENERIC_WORDS.has(w));
  return (core.length ? core : words).join('').slice(0, 30);
}

/**
 * Letters-only alternatives for a taken address, built from the school's own name and city
 * (never digits): brightfuture -> brightfutureschool, brightfuturelahore, lahorebrightfuture, bfslahore ...
 * Returns valid, non-reserved candidates in order of preference; availability is checked by the caller.
 */
export function addressCandidates(hints: { requested?: string; schoolName?: string; city?: string }): string[] {
  const words = letterWords(hints.schoolName);
  const core = words.filter((w) => !GENERIC_WORDS.has(w));
  const full = words.join('');
  const short = (core.length ? core : words).join('');
  const city = letterWords(hints.city).join('');
  const initials = words.map((w) => w[0]).join('');
  const requested = hints.requested ?? '';

  const raw = [
    short,
    full,
    short && city && short + city,
    short && city && city + short,
    full && city && full + city,
    short && 'the' + short,
    short && !short.endsWith('school') && short + 'school',
    initials.length >= 2 && city && initials + city,
    initials.length >= 2 && initials + 'school',
    requested && city && requested + city,
    requested && city && city + requested,
    requested && 'the' + requested,
    requested && requested + 'school',
    requested && 'my' + requested,
  ];

  const seen = new Set<string>();
  return raw.filter((c): c is string => {
    if (!c || c === requested || seen.has(c) || addressProblem(c)) return false;
    seen.add(c);
    return true;
  });
}
