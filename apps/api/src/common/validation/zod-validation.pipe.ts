import { type ArgumentMetadata, BadRequestException, Injectable, type PipeTransform } from '@nestjs/common';
import { isZodDto } from './zod-dto.js';

/**
 * Global pipe: validates and parses any argument whose type is a Zod DTO (see createZodDto) and returns the parsed
 * (trimmed, typed) value. Other arguments pass through unchanged. Errors use one consistent shape:
 *   { message, errors: [{ field, message }] }
 */
@Injectable()
export class ZodValidationPipe implements PipeTransform {
  transform(value: unknown, { metatype }: ArgumentMetadata): unknown {
    if (!isZodDto(metatype)) return value;
    const result = metatype.schema.safeParse(value ?? {});
    if (!result.success) {
      throw new BadRequestException({
        message: 'Please check the highlighted fields.',
        errors: result.error.issues.map((issue) => ({ field: issue.path.join('.'), message: issue.message })),
      });
    }
    return result.data;
  }
}
