/**
 * Creates (or updates the password of) the first Super Admin from SUPER_ADMIN_* in .env.
 * Run: pnpm seed:admin
 */
import 'dotenv/config';
import { PrismaPg } from '@prisma/adapter-pg';
import { hashPassword } from '../auth/utils/password.util.js';
import { SUPER_ADMIN_ROLE } from '../auth/auth.constants.js';
import { PrismaClient } from '../generated/prisma/client.js';

const { DATABASE_URL, SUPER_ADMIN_NAME, SUPER_ADMIN_EMAIL, SUPER_ADMIN_PASSWORD } = process.env;
if (!DATABASE_URL || !SUPER_ADMIN_EMAIL || !SUPER_ADMIN_PASSWORD) {
  throw new Error('Set DATABASE_URL, SUPER_ADMIN_EMAIL and SUPER_ADMIN_PASSWORD in apps/api/.env');
}
if (SUPER_ADMIN_PASSWORD.length < 12) throw new Error('SUPER_ADMIN_PASSWORD must be at least 12 characters.');

const prisma = new PrismaClient({ adapter: new PrismaPg({ connectionString: DATABASE_URL }) });
const email = SUPER_ADMIN_EMAIL.trim().toLowerCase();
const passwordHash = await hashPassword(SUPER_ADMIN_PASSWORD);

const role = await prisma.admin_roles.upsert({
  where: { slug: SUPER_ADMIN_ROLE },
  update: {},
  create: { slug: SUPER_ADMIN_ROLE, name: 'Super Admin', description: 'Full platform access', is_system: true },
});
const existing = await prisma.admins.findFirst({ where: { email } });
const admin = existing
  ? await prisma.admins.update({
      where: { id: existing.id },
      data: { password_hash: passwordHash, password_changed_at: new Date(), status: 'active', locked_until: null },
    })
  : await prisma.admins.create({
      data: { name: SUPER_ADMIN_NAME ?? 'Super Admin', email, password_hash: passwordHash, email_verified_at: new Date() },
    });
await prisma.admin_user_roles.upsert({
  where: { user_id_role_id: { user_id: admin.id, role_id: role.id } },
  update: {},
  create: { user_id: admin.id, role_id: role.id },
});
console.log(`Super Admin ready: ${email}`);
await prisma.$disconnect();
