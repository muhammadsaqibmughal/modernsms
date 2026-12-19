import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import type { Response } from 'express';
import { SESSION, SESSION_TTL_MS } from '../auth.constants.js';
import type { SessionKind } from '../auth.types.js';

/** Issues session tokens and sets/clears the httpOnly session cookie for admin or school sessions. */
@Injectable()
export class SessionService {
  constructor(
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
  ) {}

  /** Signs a token for this kind of session (its own audience, so it only works on that kind's routes). */
  issueToken(kind: SessionKind, subjectId: string): string {
    return this.jwt.sign({ sub: subjectId, kind }, { audience: SESSION[kind].audience });
  }

  /** Signs a token and stores it in the session cookie. */
  start(res: Response, kind: SessionKind, subjectId: string): void {
    res.cookie(SESSION[kind].cookie, this.issueToken(kind, subjectId), { ...this.cookieOptions(), maxAge: SESSION_TTL_MS });
  }

  end(res: Response, kind: SessionKind): void {
    res.clearCookie(SESSION[kind].cookie, this.cookieOptions());
  }

  /** Host-only cookies: admin.modernsms.org and the school app never share one. */
  private cookieOptions() {
    return {
      httpOnly: true,
      sameSite: 'lax' as const,
      secure: this.config.get<string>('COOKIE_SECURE') === 'true',
      path: '/',
    };
  }
}
