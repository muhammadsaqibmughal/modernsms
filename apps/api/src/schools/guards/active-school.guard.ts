import { type CanActivate, type ExecutionContext, ForbiddenException, Injectable } from '@nestjs/common';
import type { Request } from 'express';
import type { Principal } from '../../auth/auth.types.js';
import { SchoolPortalService } from '../school-portal.service.js';

/**
 * Backend enforcement of the onboarding status: a school account may use the school dashboard only while its
 * school is ACTIVE. The status is read from the database on every request, so approval/deactivation takes effect
 * immediately, whatever the frontend shows. Use after SchoolAuthGuard.
 */
@Injectable()
export class ActiveSchoolGuard implements CanActivate {
  constructor(private readonly schools: SchoolPortalService) {}

  async canActivate(ctx: ExecutionContext): Promise<boolean> {
    const user = ctx.switchToHttp().getRequest<Request & { user?: Principal }>().user;
    if (user?.kind !== 'school') throw new ForbiddenException('You do not have access to this page.');

    const school = await this.schools.findAccessState(user.schoolId);
    if (!school || school.deleted_at || school.status !== 'active') {
      throw new ForbiddenException({
        code: 'SCHOOL_NOT_ACTIVE',
        status: school?.status ?? 'unknown',
        message: 'Your school does not have access to the dashboard right now.',
      });
    }
    return true;
  }
}
