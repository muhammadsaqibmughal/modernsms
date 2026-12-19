import { Injectable } from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import { SESSION } from '../auth.constants.js';

/** Requires a valid Super Admin session (admin app). School tokens are rejected (different cookie and audience). */
@Injectable()
export class AdminAuthGuard extends AuthGuard(SESSION.admin.strategy) {}
