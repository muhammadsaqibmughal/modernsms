import { Injectable, UnauthorizedException } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service.js';
import { type RegisteredSchool, SchoolRegistrationService } from '../../schools/school-registration.service.js';
import { AUTH_MESSAGES } from '../auth.constants.js';
import type { SchoolPrincipal } from '../auth.types.js';
import type { SchoolLoginDto } from '../dto/school-login.dto.js';
import type { RegisterSchoolDto } from '../dto/register-school.dto.js';
import { failedLoginUpdate, isLocked, successfulLoginUpdate } from '../utils/lockout.util.js';
import { hashPassword, verifyPassword } from '../utils/password.util.js';

/** School administrator accounts (master `school_accounts`). */
@Injectable()
export class SchoolAuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly registration: SchoolRegistrationService,
  ) {}

  /** Registers a new school (status pending) at its chosen address. The school then signs in on that address. */
  async register(input: RegisterSchoolDto): Promise<RegisteredSchool> {
    const { password, ...school } = input;
    return this.registration.register({ ...school, passwordHash: await hashPassword(password) });
  }

  /**
   * Checks the credentials and returns the account id. Allowed whatever the school status, so the school can see
   * why it has no access; the dashboard itself is guarded by the school status.
   * The account must belong to the school whose address it signs in on; otherwise it is treated as a wrong login
   * (so the response does not reveal that the email exists at another school).
   */
  async verifyLogin(input: SchoolLoginDto): Promise<string> {
    const found = await this.prisma.school_accounts.findUnique({
      where: { email: input.email },
      include: { schools: { select: { slug: true } } },
    });
    const account = found?.schools.slug === input.schoolAddress ? found : null;
    const passwordOk = await verifyPassword(input.password, account?.password_hash);
    const locked = isLocked(account?.locked_until);

    if (!account || !passwordOk || locked) {
      if (account && !passwordOk && !locked) {
        await this.prisma.school_accounts.update({
          where: { id: account.id },
          data: failedLoginUpdate(account.failed_login_count),
        });
      }
      throw new UnauthorizedException(locked ? AUTH_MESSAGES.locked : AUTH_MESSAGES.invalidLogin);
    }

    await this.prisma.school_accounts.update({ where: { id: account.id }, data: successfulLoginUpdate() });
    return account.id;
  }

  /** The account behind a session, or null if it no longer exists. */
  async findAccount(id: string): Promise<Omit<SchoolPrincipal, 'kind'> | null> {
    const account = await this.prisma.school_accounts.findUnique({
      where: { id },
      select: { id: true, name: true, email: true, tenant_id: true, schools: { select: { slug: true } } },
    });
    return (
      account && {
        id: account.id,
        name: account.name,
        email: account.email,
        schoolId: account.tenant_id,
        schoolAddress: account.schools.slug,
      }
    );
  }
}
