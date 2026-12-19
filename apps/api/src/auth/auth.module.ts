import { Module } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtModule } from '@nestjs/jwt';
import { PassportModule } from '@nestjs/passport';
import { SchoolsModule } from '../schools/schools.module.js';
import { AdminAuthController } from './controllers/admin-auth.controller.js';
import { SchoolAuthController } from './controllers/school-auth.controller.js';
import { AdminAuthService } from './services/admin-auth.service.js';
import { SchoolAuthService } from './services/school-auth.service.js';
import { SessionService } from './services/session.service.js';
import { AdminJwtStrategy } from './strategies/admin-jwt.strategy.js';
import { SchoolJwtStrategy } from './strategies/school-jwt.strategy.js';

/** Sign-in, sessions and registration for Super Admins (admin app) and schools (school app). */
@Module({
  imports: [
    PassportModule,
    SchoolsModule,
    JwtModule.registerAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        secret: config.getOrThrow<string>('JWT_SECRET'),
        signOptions: { expiresIn: (config.get<string>('JWT_EXPIRES_IN') ?? '8h') as never, algorithm: 'HS256' },
      }),
    }),
  ],
  controllers: [AdminAuthController, SchoolAuthController],
  providers: [AdminAuthService, SchoolAuthService, SessionService, AdminJwtStrategy, SchoolJwtStrategy],
})
export class AuthModule {}
