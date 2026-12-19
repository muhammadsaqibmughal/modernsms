import { z } from 'zod';
import { createZodDto } from '../../common/validation/zod-dto.js';
import { SCHOOL_STATUSES } from '../school-status.js';

export const ListSchoolsQuerySchema = z.object({
  status: z.enum([...SCHOOL_STATUSES, 'all']).default('all'),
  search: z
    .string()
    .trim()
    .max(100)
    .optional()
    .transform((v) => v || undefined),
});

export class ListSchoolsQueryDto extends createZodDto(ListSchoolsQuerySchema) {}
