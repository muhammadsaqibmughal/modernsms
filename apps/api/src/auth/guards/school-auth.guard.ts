import { Injectable } from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import { SESSION } from '../auth.constants.js';

/** Requires a valid school session (school app). Admin tokens are rejected (different cookie and audience). */
@Injectable()
export class SchoolAuthGuard extends AuthGuard(SESSION.school.strategy) {}
