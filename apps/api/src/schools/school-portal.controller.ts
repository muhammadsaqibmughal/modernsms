import { Controller, Get, UseGuards } from '@nestjs/common';
import { ApiCookieAuth, ApiTags } from '@nestjs/swagger';
import { SESSION } from '../auth/auth.constants.js';
import type { SchoolPrincipal } from '../auth/auth.types.js';
import { CurrentUser } from '../auth/decorators/current-user.decorator.js';
import { SchoolAuthGuard } from '../auth/guards/school-auth.guard.js';
import { ActiveSchoolGuard } from './guards/active-school.guard.js';
import { SchoolPortalService } from './school-portal.service.js';

/** Endpoints for a signed-in school account (school app). */
@ApiTags('school')
@ApiCookieAuth(SESSION.school.cookie)
@Controller('school')
@UseGuards(SchoolAuthGuard)
export class SchoolPortalController {
  constructor(private readonly portal: SchoolPortalService) {}

  /** Status only - available in every state so the app can show the right message. Holds no school data. */
  @Get('status')
  status(@CurrentUser() user: SchoolPrincipal) {
    return this.portal.getStatus(user.schoolId);
  }

  /** The school dashboard. Refused by ActiveSchoolGuard (403 SCHOOL_NOT_ACTIVE) unless the school is ACTIVE. */
  @Get('dashboard')
  @UseGuards(ActiveSchoolGuard)
  dashboard(@CurrentUser() user: SchoolPrincipal) {
    return this.portal.getDashboard(user.schoolId, user.name);
  }
}
