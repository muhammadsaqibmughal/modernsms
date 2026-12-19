import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { APP_GUARD, APP_PIPE } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { AuthModule } from './auth/auth.module.js';
import { AuditModule } from './common/audit/audit.module.js';
import { ZodValidationPipe } from './common/validation/zod-validation.pipe.js';
import { HealthModule } from './health/health.module.js';
import { PrismaModule } from './prisma/prisma.module.js';
import { SchoolsModule } from './schools/schools.module.js';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    // default limit for every route; sign-in and registration have stricter limits on the route
    ThrottlerModule.forRoot([{ ttl: 60_000, limit: 120 }]),
    PrismaModule,
    AuditModule,
    HealthModule,
    SchoolsModule,
    AuthModule,
  ],
  providers: [
    { provide: APP_GUARD, useClass: ThrottlerGuard },
    // validates every @Body/@Query/@Param typed with a Zod DTO (see common/validation/zod-dto.ts)
    { provide: APP_PIPE, useClass: ZodValidationPipe },
  ],
})
export class AppModule {}
