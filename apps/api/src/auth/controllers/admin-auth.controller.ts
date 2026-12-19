import { Body, Controller, Get, HttpCode, Post, Req, Res, UseGuards } from '@nestjs/common';
import { ApiBody, ApiCookieAuth, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import type { Request, Response } from 'express';
import { SESSION } from '../auth.constants.js';
import type { AdminPrincipal } from '../auth.types.js';
import { CurrentUser } from '../decorators/current-user.decorator.js';
import { LoginDto } from '../dto/login.dto.js';
import { AdminAuthGuard } from '../guards/admin-auth.guard.js';
import { AdminAuthService } from '../services/admin-auth.service.js';
import { SessionService } from '../services/session.service.js';

/** Super Admin sign-in for the admin app (admin.modernsms.org). */
@ApiTags('auth: admin')
@Controller('auth/admin')
export class AdminAuthController {
  constructor(
    private readonly admins: AdminAuthService,
    private readonly sessions: SessionService,
  ) {}

  @Post('login')
  @HttpCode(200)
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @ApiBody({ schema: LoginDto.jsonSchema })
  async login(@Body() body: LoginDto, @Req() req: Request, @Res({ passthrough: true }) res: Response) {
    const adminId = await this.admins.verifyLogin(body, { ip: req.ip, userAgent: req.headers['user-agent'] });
    this.sessions.start(res, 'admin', adminId);
    return { ok: true };
  }

  @Post('logout')
  @HttpCode(200)
  logout(@Res({ passthrough: true }) res: Response) {
    this.sessions.end(res, 'admin');
    return { ok: true };
  }

  @Get('me')
  @ApiCookieAuth(SESSION.admin.cookie)
  @UseGuards(AdminAuthGuard)
  me(@CurrentUser() admin: AdminPrincipal) {
    return admin;
  }
}
