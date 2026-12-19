import { Body, Controller, Get, HttpCode, Post, Res, UseGuards } from '@nestjs/common';
import { ApiBody, ApiCookieAuth, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import type { Response } from 'express';
import { SESSION } from '../auth.constants.js';
import type { SchoolPrincipal } from '../auth.types.js';
import { CurrentUser } from '../decorators/current-user.decorator.js';
import { RegisterSchoolDto } from '../dto/register-school.dto.js';
import { SchoolLoginDto } from '../dto/school-login.dto.js';
import { SchoolAuthGuard } from '../guards/school-auth.guard.js';
import { SchoolAuthService } from '../services/school-auth.service.js';
import { SessionService } from '../services/session.service.js';

/** School registration (main site) and sign-in (on the school's own address) for the school app. */
@ApiTags('auth: school')
@Controller('auth/school')
export class SchoolAuthController {
  constructor(
    private readonly schools: SchoolAuthService,
    private readonly sessions: SessionService,
  ) {}

  /**
   * Registers the school at its chosen address. No session is started here: the session cookie belongs to the
   * school's own address, so the school signs in there.
   */
  @Post('register')
  @Throttle({ default: { limit: 5, ttl: 60_000 } })
  @ApiBody({ schema: RegisterSchoolDto.jsonSchema })
  async register(@Body() body: RegisterSchoolDto) {
    return { ok: true, ...(await this.schools.register(body)) };
  }

  @Post('login')
  @HttpCode(200)
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @ApiBody({ schema: SchoolLoginDto.jsonSchema })
  async login(@Body() body: SchoolLoginDto, @Res({ passthrough: true }) res: Response) {
    this.sessions.start(res, 'school', await this.schools.verifyLogin(body));
    return { ok: true };
  }

  @Post('logout')
  @HttpCode(200)
  logout(@Res({ passthrough: true }) res: Response) {
    this.sessions.end(res, 'school');
    return { ok: true };
  }

  @Get('me')
  @ApiCookieAuth(SESSION.school.cookie)
  @UseGuards(SchoolAuthGuard)
  me(@CurrentUser() account: SchoolPrincipal) {
    return account;
  }
}
