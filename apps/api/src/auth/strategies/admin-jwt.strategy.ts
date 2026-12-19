import { Injectable, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PassportStrategy } from '@nestjs/passport';
import { Strategy } from 'passport-jwt';
import { AUTH_MESSAGES, SESSION } from '../auth.constants.js';
import type { AdminPrincipal, JwtPayload } from '../auth.types.js';
import { AdminAuthService } from '../services/admin-auth.service.js';
import { jwtOptions } from './jwt-options.js';

/** Super Admin session. Re-loads the admin on every request, so a disabled admin loses access immediately. */
@Injectable()
export class AdminJwtStrategy extends PassportStrategy(Strategy, SESSION.admin.strategy) {
  constructor(
    config: ConfigService,
    private readonly admins: AdminAuthService,
  ) {
    super(jwtOptions(config, 'admin'));
  }

  async validate(payload: JwtPayload): Promise<AdminPrincipal> {
    const admin = payload.kind === 'admin' ? await this.admins.findActiveAdmin(payload.sub) : null;
    if (!admin) throw new UnauthorizedException(AUTH_MESSAGES.sessionEnded);
    return { kind: 'admin', ...admin };
  }
}
