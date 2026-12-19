import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import cookieParser from 'cookie-parser';
import { AppModule } from './app.module.js';
import { SESSION } from './auth/auth.constants.js';

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);
  app.setGlobalPrefix('api');
  app.use(cookieParser());
  app.set('trust proxy', 'loopback'); // real client IP behind the Next.js dev proxy / Traefik
  // Browsers reach the API through each app's same-origin /api proxy; CORS is only for direct calls from these origins.
  const origins = [process.env.WEB_ORIGIN ?? 'http://localhost:3000', process.env.ADMIN_ORIGIN ?? 'http://localhost:3001'];
  app.enableCors({ origin: origins, credentials: true });

  const docs = new DocumentBuilder()
    .setTitle('ModernSMS API')
    .setDescription('Master database: school registration (school app) and onboarding approval (admin app).')
    .setVersion('0.1.0')
    .addCookieAuth(SESSION.admin.cookie, undefined, SESSION.admin.cookie)
    .addCookieAuth(SESSION.school.cookie, undefined, SESSION.school.cookie)
    .addBearerAuth()
    .build();
  SwaggerModule.setup('api/docs', app, () => SwaggerModule.createDocument(app, docs));

  app.enableShutdownHooks();
  await app.listen(process.env.PORT ?? 4000);
}
await bootstrap();
