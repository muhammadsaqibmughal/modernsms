import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../prisma/prisma.service.js';
import { ADDRESS_MESSAGES, addressCandidates, addressProblem } from './school-address.js';

export interface AddressHints {
  schoolName?: string;
  city?: string;
}

export interface AddressCheck {
  address: string;
  available: boolean;
  /** Why it is not available (format, reserved or taken). */
  message?: string;
  /** Free letters-only alternatives, when it is not available. */
  suggestions: string[];
}

const MAX_SUGGESTIONS = 4;

/** Availability, suggestions and lookup of school web addresses (schools.slug). */
@Injectable()
export class SchoolAddressService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
  ) {}

  /** Root domain schools live under: brightfuture -> brightfuture.<root>. */
  get rootDomain(): string {
    return this.config.get<string>('SCHOOL_ROOT_DOMAIN') ?? 'modernsms.org';
  }

  hostname(address: string): string {
    return `${address}.${this.rootDomain}`;
  }

  async isTaken(address: string): Promise<boolean> {
    return !!(await this.prisma.schools.findUnique({ where: { slug: address }, select: { id: true } }));
  }

  /** Is `address` free to register? If not, why, plus free alternatives built from the school's name and city. */
  async check(address: string, hints: AddressHints = {}): Promise<AddressCheck> {
    const problem = addressProblem(address);
    const taken = !problem && (await this.isTaken(address));
    if (!problem && !taken) return { address, available: true, suggestions: [] };
    return {
      address,
      available: false,
      message: problem ?? ADDRESS_MESSAGES.taken,
      suggestions: await this.suggest({ ...hints, requested: address }),
    };
  }

  /** Up to 4 free addresses, in order of preference. */
  async suggest(hints: AddressHints & { requested?: string }): Promise<string[]> {
    const candidates = addressCandidates(hints);
    if (candidates.length === 0) return [];
    const taken = await this.prisma.schools.findMany({ where: { slug: { in: candidates } }, select: { slug: true } });
    const takenSet = new Set(taken.map((t) => t.slug));
    return candidates.filter((c) => !takenSet.has(c)).slice(0, MAX_SUGGESTIONS);
  }

  /**
   * The school at an address, for the "enter your school's address" screen and the school's own sign-in page.
   * Only the public name is returned. Any registered school resolves (pending/rejected/inactive schools still sign in
   * to see their status).
   */
  async findByAddress(address: string): Promise<{ address: string; schoolName: string } | null> {
    if (addressProblem(address)) return null;
    const school = await this.prisma.schools.findFirst({
      where: { slug: address, deleted_at: null },
      select: { slug: true, school_name: true },
    });
    return school && { address: school.slug, schoolName: school.school_name };
  }
}
