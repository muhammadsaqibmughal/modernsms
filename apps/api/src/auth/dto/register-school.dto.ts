import { z } from 'zod';
import { createZodDto } from '../../common/validation/zod-dto.js';
import { schoolAddressField } from '../../schools/dto/school-address.dto.js';
import { emailField, newPasswordField, phoneField } from './fields.js';

export const RegisterSchoolSchema = z.object({
  schoolName: z.string().trim().min(3, 'Enter the school name.').max(200),
  /** The school's web address: brightfuture -> brightfuture.modernsms.org */
  slug: schoolAddressField,
  city: z.string().trim().min(2, 'Enter the city.').max(100),
  address: z
    .string()
    .trim()
    .max(500)
    .optional()
    .transform((v) => v || undefined),
  schoolPhone: phoneField,
  estimatedStudents: z.coerce.number().int().min(1).max(100000).optional(),
  adminName: z.string().trim().min(2, 'Enter your name.').max(150),
  adminEmail: emailField,
  password: newPasswordField,
});

export class RegisterSchoolDto extends createZodDto(RegisterSchoolSchema) {}
