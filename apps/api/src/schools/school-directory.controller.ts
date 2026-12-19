import { Controller, Get, NotFoundException, Param, Query } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { AddressCheckQueryDto, AddressParamsDto } from './dto/school-address.dto.js';
import { SchoolAddressService } from './school-address.service.js';

/** Public (no session) lookups of school web addresses, used by registration and the address screen. */
@ApiTags('public: schools')
@Controller('public/schools')
@Throttle({ default: { limit: 60, ttl: 60_000 } })
export class SchoolDirectoryController {
  constructor(private readonly addresses: SchoolAddressService) {}

  /** Is this address free? If not: why, and letters-only suggestions based on the school's name and city. */
  @Get('address-check')
  check(@Query() query: AddressCheckQueryDto) {
    return this.addresses.check(query.address, { schoolName: query.schoolName, city: query.city });
  }

  /** The school at this address (public name only), or 404. */
  @Get(':address')
  async find(@Param() params: AddressParamsDto) {
    const school = await this.addresses.findByAddress(params.address);
    if (!school) throw new NotFoundException('No school uses this address. Check the spelling and try again.');
    return school;
  }
}
