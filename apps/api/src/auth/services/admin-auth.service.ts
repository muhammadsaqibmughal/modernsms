import { Injectable, UnauthorizedException } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service.js';
import { AUTH_MESSAGES, SUPER_ADMIN_ROLE } from '../auth.constants.js';
import type { AdminPrincipal, RequestMeta } from '../auth.types.js';
import type { LoginDto } from '../dto/login.dto.js';
import { failedLoginUpdate, isLocked, successfulLoginUpdate } from '../utils/lockout.util.js';
import { verifyPassword } from '../utils/password.util.js';

const hasSuperAdminRole = { some: { admin_roles: { slug: SUPER_ADMIN_ROLE } } };

/** Super Admin accounts (master `admins` with the super_admin role). */
@Injectable()
export class AdminAuthService {
  constructor(private readonly prisma: PrismaService) {}

  /** Checks the credentials and returns the admin's id. Every attempt is recorded in `admin_logins`. */
  async verifyLogin(input: LoginDto, meta: RequestMeta): Promise<string> {
    const admin = await this.prisma.admins.findFirst({
      where: { email: input.email, deleted_at: null },
      select: {
        id: true,
        status: true,
        password_hash: true,
        failed_login_count: true,
        locked_until: true,
        admin_user_roles_admin_user_roles_user_idToadmins: {
          where: { admin_roles: { slug: SUPER_ADMIN_ROLE } },
          select: { id: true },
        },
      },
    });
    const passwordOk = await verifyPassword(input.password, admin?.password_hash);
    const locked = isLocked(admin?.locked_until);
    const isSuperAdmin = !!admin?.admin_user_roles_admin_user_roles_user_idToadmins.length;

    if (!admin || !passwordOk || locked || admin.status !== 'active' || !isSuperAdmin) {
      if (admin && !passwordOk && !locked) {
        await this.prisma.admins.update({ where: { id: admin.id }, data: failedLoginUpdate(admin.failed_login_count) });
      }
      await this.recordAttempt(admin?.id ?? null, input.email, locked ? 'locked' : 'failed', meta);
      throw new UnauthorizedException(locked ? AUTH_MESSAGES.locked : AUTH_MESSAGES.invalidLogin);
    }

    await this.prisma.admins.update({ where: { id: admin.id }, data: successfulLoginUpdate() });
    await this.recordAttempt(admin.id, input.email, 'success', meta);
    return admin.id;
  }

  /** The admin behind a session, or null if the account is no longer an active Super Admin. */
  findActiveAdmin(id: string): Promise<Omit<AdminPrincipal, 'kind'> | null> {
    return this.prisma.admins.findFirst({
      where: { id, status: 'active', deleted_at: null, admin_user_roles_admin_user_roles_user_idToadmins: hasSuperAdminRole },
      select: { id: true, name: true, email: true },
    });
  }

  private async recordAttempt(userId: string | null, email: string, status: string, meta: RequestMeta) {
    await this.prisma.admin_logins.create({
      data: {
        user_id: userId,
        attempted_email: email,
        status,
        ip_address: meta.ip && /^[0-9a-fA-F:.]+$/.test(meta.ip) ? meta.ip : null,
        user_agent: meta.userAgent?.slice(0, 500),
      },
    });
  }
}
