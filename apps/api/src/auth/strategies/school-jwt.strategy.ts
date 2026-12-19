import { Injectable, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PassportStrategy } from '@nestjs/passport';
import { Strategy } from 'passport-jwt';
import { AUTH_MESSAGES, SESSION } from '../auth.constants.js';
import type { JwtPayload, SchoolPrincipal } from '../auth.types.js';
import { SchoolAuthService } from '../services/school-auth.service.js';
import { jwtOptions } from './jwt-options.js';

/** School account session. Re-loads the account; the school's status is checked by ActiveSchoolGuard. */
@Injectable()
export class SchoolJwtStrategy extends PassportStrategy(Strategy, SESSION.school.strategy) {
  constructor(
    config: ConfigService,
    private readonly accounts: SchoolAuthService,
  ) {
    super(jwtOptions(config, 'school'));
  }

  async validate(payload: JwtPayload): Promise<SchoolPrincipal> {
    const account = payload.kind === 'school' ? await this.accounts.findAccount(payload.sub) : null;
    if (!account) throw new UnauthorizedException(AUTH_MESSAGES.sessionEnded);
    return { kind: 'school', ...account };
  }
}
