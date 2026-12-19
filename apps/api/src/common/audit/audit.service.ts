import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../generated/prisma/client.js';
import { PrismaService } from '../../prisma/prisma.service.js';

export interface AuditEntry {
  action: string;
  entityType: string;
  entityId?: string;
  tenantId?: string;
  actorId?: string;
  oldValues?: Prisma.InputJsonValue;
  newValues?: Prisma.InputJsonValue;
  metadata?: Prisma.InputJsonValue;
}

/** Writes rows to the append-only master `audit_logs` table. Pass `tx` to write inside a transaction. */
@Injectable()
export class AuditService {
  constructor(private readonly prisma: PrismaService) {}

  async record(entry: AuditEntry, tx: Prisma.TransactionClient = this.prisma): Promise<void> {
    await tx.audit_logs.create({
      data: {
        action: entry.action,
        entity_type: entry.entityType,
        entity_id: entry.entityId,
        tenant_id: entry.tenantId,
        actor_id: entry.actorId,
        old_values: entry.oldValues,
        new_values: entry.newValues,
        metadata: entry.metadata ?? {},
      },
    });
  }
}
