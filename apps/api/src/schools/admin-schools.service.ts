import { BadRequestException, ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import type { Prisma } from '../generated/prisma/client.js';
import { AuditService } from '../common/audit/audit.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import {
  adminSchoolSelect,
  schoolHistorySelect,
  toAdminSchoolView,
  toHistoryItem,
} from './school.mapper.js';
import { SCHOOL_STATUSES, type SchoolAction, type SchoolStatus, TRANSITIONS } from './school-status.js';

const MAX_LIST = 500;
const HISTORY_LIMIT = 20;

/** Super Admin view of all schools and the onboarding status workflow. */
@Injectable()
export class AdminSchoolsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  /** Number of schools per status, plus the total. */
  async summary(): Promise<Record<SchoolStatus | 'total', number>> {
    const groups = await this.prisma.schools.groupBy({
      by: ['status'],
      where: { deleted_at: null },
      _count: { _all: true },
    });
    const counts = Object.fromEntries(SCHOOL_STATUSES.map((s) => [s, 0])) as Record<SchoolStatus, number>;
    for (const g of groups) if (g.status in counts) counts[g.status as SchoolStatus] = g._count._all;
    return { ...counts, total: Object.values(counts).reduce((a, b) => a + b, 0) };
  }

  async list(status: SchoolStatus | 'all', search?: string) {
    const rows = await this.prisma.schools.findMany({
      where: this.listFilter(status, search),
      select: adminSchoolSelect,
      // pending requests: oldest waiting first; everything else: newest first
      orderBy: [{ created_at: status === 'pending' ? 'asc' : 'desc' }],
      take: MAX_LIST,
    });
    return rows.map(toAdminSchoolView);
  }

  async get(id: string) {
    const school = await this.prisma.schools.findFirst({ where: { id, deleted_at: null }, select: adminSchoolSelect });
    if (!school) throw new NotFoundException('School not found.');
    const history = await this.prisma.audit_logs.findMany({
      where: { tenant_id: id, entity_type: 'school' },
      orderBy: { created_at: 'desc' },
      take: HISTORY_LIMIT,
      select: schoolHistorySelect,
    });
    return { ...toAdminSchoolView(school), history: history.map(toHistoryItem) };
  }

  /** Applies a Super Admin action (approve / reject / activate / deactivate) and records it in the audit log. */
  async changeStatus(id: string, action: SchoolAction, adminId: string, reason?: string) {
    const rule = TRANSITIONS[action];
    if (rule.needsReason && !reason) {
      throw new BadRequestException({
        message: 'Please give a reason. The school will see it.',
        errors: [{ field: 'reason', message: 'A reason is required.' }],
      });
    }

    return this.prisma.$transaction(async (tx) => {
      const current = await tx.schools.findFirst({ where: { id, deleted_at: null }, select: { status: true } });
      if (!current) throw new NotFoundException('School not found.');

      // Conditional update: succeeds only if the status is still one this action may start from (no lost updates).
      const updated = await tx.schools.updateMany({
        where: { id, status: { in: [...rule.from] }, deleted_at: null },
        data: this.statusChange(action, adminId, reason),
      });
      if (updated.count !== 1) {
        throw new ConflictException(
          `This school is ${current.status}, so it cannot be ${rule.pastTense}. Refresh the page.`,
        );
      }

      await this.audit.record(
        {
          action: `school.${action}`,
          entityType: 'school',
          entityId: id,
          tenantId: id,
          actorId: adminId,
          oldValues: { status: current.status },
          newValues: { status: rule.to },
          metadata: reason ? { reason } : {},
        },
        tx,
      );
      return { id, status: rule.to };
    });
  }

  private listFilter(status: SchoolStatus | 'all', search?: string): Prisma.schoolsWhereInput {
    const where: Prisma.schoolsWhereInput = { deleted_at: null };
    if (status !== 'all') where.status = status;
    if (search) {
      where.OR = ['school_name', 'tenant_code', 'slug', 'city', 'contact_email'].map((field) => ({
        [field]: { contains: search, mode: 'insensitive' },
      }));
    }
    return where;
  }

  private statusChange(action: SchoolAction, adminId: string, reason?: string) {
    const rule = TRANSITIONS[action];
    const now = new Date();
    const data: Prisma.schoolsUncheckedUpdateManyInput = {
      status: rule.to,
      status_reason: rule.needsReason ? reason : null,
      status_changed_at: now,
      status_changed_by: adminId,
    };
    if (action === 'approve') {
      data.approved_at = now;
      data.approved_by = adminId;
      data.onboarding_status = 'incomplete';
    }
    return data;
  }
}
