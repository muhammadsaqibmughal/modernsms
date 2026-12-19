import { schoolAddressField } from '../../schools/dto/school-address.dto.js';
import { createZodDto } from '../../common/validation/zod-dto.js';
import { LoginSchema } from './login.dto.js';

/** School sign-in happens on the school's own address, so the account must belong to that school. */
export const SchoolLoginSchema = LoginSchema.extend({ schoolAddress: schoolAddressField });

export class SchoolLoginDto extends createZodDto(SchoolLoginSchema) {}
