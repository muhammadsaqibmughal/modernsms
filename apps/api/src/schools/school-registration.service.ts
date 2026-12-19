import { ConflictException, Injectable } from '@nestjs/common';
import { Prisma } from '../generated/prisma/client.js';
import { AuditService } from '../common/audit/audit.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { ADDRESS_MESSAGES } from './school-address.js';
import { SchoolAddressService } from './school-address.service.js';

export interface NewSchool {
  schoolName: string;
  /** The web address the school chose: brightfuture -> brightfuture.modernsms.org (already validated). */
  slug: string;
  city: string;
  address?: string;
  schoolPhone: string;
  estimatedStudents?: number;
  adminName: string;
  adminEmail: string;
  passwordHash: string;
}

export interface RegisteredSchool {
  schoolCode: string;
  /** The school's web address (slug). */
  address: string;
  hostname: string;
}

const EMAIL_TAKEN = 'An account with this email already exists. Please sign in.';

/**
 * Creates a new school (status `pending`, School ID assigned by the database), its primary subdomain and its
 * administrator account in one transaction, and records it in the audit log.
 */
@Injectable()
export class SchoolRegistrationService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly addresses: SchoolAddressService,
  ) {}

  async register(input: NewSchool): Promise<RegisteredSchool> {
    if (await this.emailTaken(input.adminEmail)) throw new ConflictException(EMAIL_TAKEN);
    if (await this.addresses.isTaken(input.slug)) throw await this.addressTaken(input);

    try {
      return await this.prisma.$transaction(async (tx) => {
        const school = await tx.schools.create({
          data: {
            school_name: input.schoolName,
            slug: input.slug,
            contact_email: input.adminEmail,
            contact_phone: input.schoolPhone,
            city: input.city,
            address: input.address,
            estimated_students: input.estimatedStudents,
            // status and onboarding_status default to 'pending'
          },
        });
        const hostname = this.addresses.hostname(school.slug);
        // covered by the wildcard DNS record and certificate, so it is usable straight away
        await tx.school_domains.create({
          data: {
            tenant_id: school.id,
            domain: hostname,
            domain_type: 'subdomain',
            is_primary: true,
            verification_status: 'verified',
            ssl_status: 'active',
            verified_at: new Date(),
          },
        });
        await tx.school_accounts.create({
          data: {
            tenant_id: school.id,
            name: input.adminName,
            email: input.adminEmail,
            phone: input.schoolPhone,
            password_hash: input.passwordHash,
          },
        });
        await this.audit.record(
          {
            action: 'school.registered',
            entityType: 'school',
            entityId: school.id,
            tenantId: school.id,
            newValues: { status: 'pending', school_name: school.school_name, tenant_code: school.tenant_code, slug: school.slug },
          },
          tx,
        );
        return { schoolCode: school.tenant_code, address: school.slug, hostname };
      });
    } catch (e) {
      // two registrations with the same address or email at the same moment
      if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
        throw (await this.addresses.isTaken(input.slug)) ? await this.addressTaken(input) : new ConflictException(EMAIL_TAKEN);
      }
      throw e;
    }
  }

  private async emailTaken(email: string): Promise<boolean> {
    return !!(await this.prisma.school_accounts.findUnique({ where: { email }, select: { id: true } }));
  }

  /** 409 shaped like a validation error on the `slug` field, with free alternatives. */
  private async addressTaken(input: NewSchool): Promise<ConflictException> {
    const suggestions = await this.addresses.suggest({ requested: input.slug, schoolName: input.schoolName, city: input.city });
    return new ConflictException({
      message: ADDRESS_MESSAGES.taken,
      errors: [{ field: 'slug', message: ADDRESS_MESSAGES.taken }],
      suggestions,
    });
  }
}
