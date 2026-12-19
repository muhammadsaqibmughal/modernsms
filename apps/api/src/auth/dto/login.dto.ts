import { z } from 'zod';
import { createZodDto } from '../../common/validation/zod-dto.js';
import { emailField } from './fields.js';

export const LoginSchema = z.object({
  email: emailField,
  password: z.string().min(1, 'Enter your password.').max(128),
});

export class LoginDto extends createZodDto(LoginSchema) {}
