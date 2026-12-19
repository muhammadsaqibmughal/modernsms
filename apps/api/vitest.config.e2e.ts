import 'dotenv/config';
import { defineConfig } from 'vitest/config';

// E2E tests run against a separate, throwaway database (rebuilt by `pretest:e2e`), never the dev database:
// the master audit log is append-only, so test rows could not be cleaned up afterwards.
const devUrl = process.env.DATABASE_URL ?? '';
const testUrl = process.env.E2E_DATABASE_URL ?? devUrl.replace(/\/([^/?]+)(\?.*)?$/, '/$1_test$2');

export default defineConfig({
  resolve: { tsconfigPaths: true },
  test: {
    globals: true,
    root: './',
    include: ['**/*.e2e-spec.ts'],
    env: { DATABASE_URL: testUrl },
  },
});
