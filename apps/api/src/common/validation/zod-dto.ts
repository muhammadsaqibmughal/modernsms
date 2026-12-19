import { z } from 'zod';

/** A DTO class backed by a Zod schema: the class gives the type, the static schema validates and documents it. */
export interface ZodDtoClass<T extends z.ZodType> {
  new (): z.output<T>;
  readonly schema: T;
  /** JSON Schema of the request shape, for Swagger (`@ApiBody({ schema: Dto.jsonSchema })`). */
  readonly jsonSchema: Record<string, unknown>;
}

/**
 * Creates a DTO class from a Zod schema:
 *   export class LoginDto extends createZodDto(LoginSchema) {}
 * The global ZodValidationPipe validates any @Body/@Query/@Param typed with such a class.
 */
export function createZodDto<T extends z.ZodType>(schema: T): ZodDtoClass<T> {
  class ZodDto {
    static readonly schema = schema;
    static readonly jsonSchema = z.toJSONSchema(schema, { io: 'input' }) as Record<string, unknown>;
  }
  return ZodDto as unknown as ZodDtoClass<T>;
}

export function isZodDto(metatype: unknown): metatype is ZodDtoClass<z.ZodType> {
  return typeof metatype === 'function' && (metatype as { schema?: unknown }).schema instanceof z.ZodType;
}
