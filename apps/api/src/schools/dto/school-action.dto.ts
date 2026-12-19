import { z } from 'zod';
import { createZodDto } from '../../common/validation/zod-dto.js';
import { SCHOOL_ACTIONS } from '../school-status.js';

export const SchoolIdParamsSchema = z.object({ id: z.uuid('Invalid school id.') });
export class SchoolIdParamsDto extends createZodDto(SchoolIdParamsSchema) {}

export const SchoolActionParamsSchema = SchoolIdParamsSchema.extend({ action: z.enum(SCHOOL_ACTIONS) });
export class SchoolActionParamsDto extends createZodDto(SchoolActionParamsSchema) {}

/** Reason for reject/deactivate (required for those two; checked by the service). Shown to the school. */
export const SchoolActionBodySchema = z.object({
  reason: z
    .string()
    .trim()
    .max(500)
    .optional()
    .transform((v) => v || undefined),
});
export class SchoolActionBodyDto extends createZodDto(SchoolActionBodySchema) {}
