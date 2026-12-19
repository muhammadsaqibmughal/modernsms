import 'dotenv/config';
import { defineConfig, env } from 'prisma/config';

// The master database is created from database_final/master/master_schema.sql (source of truth).
// Prisma models are pulled from it with `pnpm prisma:pull`; Prisma migrations are not used.
export default defineConfig({
  schema: 'prisma/schema.prisma',
  datasource: { url: env('DATABASE_URL') },
});
