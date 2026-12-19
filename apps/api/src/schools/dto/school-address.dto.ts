import { z } from 'zod';
import { createZodDto } from '../../common/validation/zod-dto.js';
import { ADDRESS_MESSAGES, isReservedAddress, SCHOOL_ADDRESS_PATTERN } from '../school-address.js';

/** A school web address as typed: trimmed and lowercased, then letters only and not reserved. */
export const schoolAddressField = z
  .string()
  .trim()
  .toLowerCase()
  .regex(SCHOOL_ADDRESS_PATTERN, ADDRESS_MESSAGES.format)
  .refine((v) => !isReservedAddress(v), ADDRESS_MESSAGES.reserved);

/** Looser: any text (the service reports what is wrong with it, with suggestions). */
export const AddressCheckQuerySchema = z.object({
  address: z.string().trim().toLowerCase().max(100),
  schoolName: z.string().trim().max(200).optional(),
  city: z.string().trim().max(100).optional(),
});
export class AddressCheckQueryDto extends createZodDto(AddressCheckQuerySchema) {}

export const AddressParamsSchema = z.object({
  address: z.string().trim().toLowerCase().max(100),
});
export class AddressParamsDto extends createZodDto(AddressParamsSchema) {}
