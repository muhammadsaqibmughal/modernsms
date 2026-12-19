import type { ConfigService } from '@nestjs/config';
import type { Request } from 'express';
import { ExtractJwt, type StrategyOptionsWithoutRequest } from 'passport-jwt';
import { SESSION } from '../auth.constants.js';
import type { SessionKind } from '../auth.types.js';

/**
 * Token comes from this kind's httpOnly cookie (web apps) or an Authorization: Bearer header (mobile/API clients),
 * and must carry this kind's audience.
 */
export function jwtOptions(config: ConfigService, kind: SessionKind): StrategyOptionsWithoutRequest {
  return {
    jwtFromRequest: ExtractJwt.fromExtractors([
      (req: Request) => (req?.cookies?.[SESSION[kind].cookie] as string | undefined) ?? null,
      ExtractJwt.fromAuthHeaderAsBearerToken(),
    ]),
    ignoreExpiration: false,
    secretOrKey: config.getOrThrow<string>('JWT_SECRET'),
    algorithms: ['HS256'],
    audience: SESSION[kind].audience,
  };
}
