import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import {
  schoolDashboardSelect,
  schoolStatusSelect,
  toSchoolDashboardView,
  toSchoolStatusView,
} from './school.mapper.js';

/** What a signed-in school sees about itself. */
@Injectable()
export class SchoolPortalService {
  constructor(private readonly prisma: PrismaService) {}

  /** Current status (and live/deleted flag) of a school; used by ActiveSchoolGuard on every request. */
  findAccessState(schoolId: string) {
    return this.prisma.schools.findUnique({
      where: { id: schoolId },
      select: { status: true, deleted_at: true },
    });
  }

  async getStatus(schoolId: string) {
    const school = await this.prisma.schools.findUnique({ where: { id: schoolId }, select: schoolStatusSelect });
    if (!school) throw new NotFoundException('School not found.');
    return toSchoolStatusView(school);
  }

  async getDashboard(schoolId: string, welcomeName: string) {
    const school = await this.prisma.schools.findUnique({ where: { id: schoolId }, select: schoolDashboardSelect });
    if (!school) throw new NotFoundException('School not found.');
    return toSchoolDashboardView(school, welcomeName);
  }
}
