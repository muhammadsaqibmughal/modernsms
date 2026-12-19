// Access-control checks against the throwaway test database sms_master_test (rebuilt by `pretest:e2e`;
// the database container must be running: `pnpm db:up`).
import { INestApplication } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { Test, TestingModule } from '@nestjs/testing';
import cookieParser from 'cookie-parser';
import request from 'supertest';
import { App } from 'supertest/types.js';
import { AppModule } from './../src/app.module.js';
import { hashPassword } from './../src/auth/utils/password.util.js';
import { SESSION, SUPER_ADMIN_ROLE } from './../src/auth/auth.constants.js';
import { PrismaService } from './../src/prisma/prisma.service.js';

describe('School onboarding access (e2e)', () => {
  let app: INestApplication<App>;
  let prisma: PrismaService;
  let jwt: JwtService;
  const email = `e2e-${Date.now()}@example.test`;
  let adminId: string;

  beforeAll(async () => {
    const dbName = new URL(process.env.DATABASE_URL ?? 'postgresql://x/none').pathname.slice(1);
    if (!dbName.endsWith('_test')) throw new Error(`Refusing to run e2e tests against database "${dbName}"`);
    const moduleFixture: TestingModule = await Test.createTestingModule({ imports: [AppModule] }).compile();
    app = moduleFixture.createNestApplication();
    app.use(cookieParser());
    app.setGlobalPrefix('api');
    await app.init();
    prisma = app.get(PrismaService);
    jwt = app.get(JwtService);

    // a Super Admin of the test database's own
    const role = await prisma.admin_roles.upsert({
      where: { slug: SUPER_ADMIN_ROLE },
      update: {},
      create: { slug: SUPER_ADMIN_ROLE, name: 'Super Admin', is_system: true },
    });
    const admin = await prisma.admins.create({
      data: { name: 'E2E Super Admin', email: `admin-${email}`, password_hash: await hashPassword('E2eadmin12345') },
    });
    await prisma.admin_user_roles.create({ data: { user_id: admin.id, role_id: role.id } });
    adminId = admin.id;
  });

  afterAll(async () => {
    await app.close();
  });

  it('health check works', () => request(app.getHttpServer()).get('/api/health').expect(200));

  it('rejects requests without a session', async () => {
    await request(app.getHttpServer()).get('/api/school/status').expect(401);
    await request(app.getHttpServer()).get('/api/admin/schools').expect(401);
    await request(app.getHttpServer()).get('/api/auth/admin/me').expect(401);
    await request(app.getHttpServer()).get('/api/auth/school/me').expect(401);
  });

  it('a pending school can see its status but not the dashboard; its session never works on admin routes', async () => {
    const agent = request.agent(app.getHttpServer());
    const reg = await agent.post('/api/auth/school/register').send({
      schoolName: 'E2E Test School',
      slug: 'testschool',
      city: 'Lahore',
      schoolPhone: '0300 0000000',
      adminName: 'E2E Admin',
      adminEmail: email,
      password: 'E2etest12345',
    });
    expect(reg.status).toBe(201);
    expect(reg.body).toMatchObject({ address: 'testschool', hostname: 'testschool.modernsms.org' });
    expect(reg.body.schoolCode).toMatch(/^SCH\d{5}$/);
    // registration does not sign in: the session belongs to the school's own address
    expect(String(reg.headers['set-cookie'] ?? '')).not.toContain(`${SESSION.school.cookie}=`);

    // sign-in only works on the school's own address
    const login = { email, password: 'E2etest12345' };
    const other = await agent.post('/api/auth/school/login').send({ ...login, schoolAddress: 'someotherschool' }).expect(401);
    expect(other.body.message).toBe('Incorrect email or password.');
    const signIn = await agent.post('/api/auth/school/login').send({ ...login, schoolAddress: 'testschool' }).expect(200);
    expect((await agent.get('/api/auth/school/me').expect(200)).body.schoolAddress).toBe('testschool');

    const status = await agent.get('/api/school/status').expect(200);
    expect(status.body.status).toBe('pending');

    const dash = await agent.get('/api/school/dashboard').expect(403);
    expect(dash.body.code).toBe('SCHOOL_NOT_ACTIVE');

    // the school cookie is not read by admin routes, and its token is refused even when sent as a bearer
    await agent.get('/api/admin/schools').expect(401);
    const token = /msms_school_session=([^;]+)/.exec(String(signIn.headers['set-cookie']))![1];
    await request(app.getHttpServer()).get('/api/admin/schools').set('Authorization', `Bearer ${token}`).expect(401);
  });

  it('a Super Admin token is refused on school routes', async () => {
    const adminToken = jwt.sign({ sub: adminId, kind: 'admin' }, { audience: SESSION.admin.audience });
    await request(app.getHttpServer()).get('/api/admin/schools/summary').set('Authorization', `Bearer ${adminToken}`).expect(200);
    await request(app.getHttpServer()).get('/api/school/status').set('Authorization', `Bearer ${adminToken}`).expect(401);
    // a token claiming kind 'admin' but signed for the school audience is refused by admin routes
    const mixed = jwt.sign({ sub: adminId, kind: 'admin' }, { audience: SESSION.school.audience });
    await request(app.getHttpServer()).get('/api/admin/schools/summary').set('Authorization', `Bearer ${mixed}`).expect(401);
  });

  it('validation errors use one shape', async () => {
    const res = await request(app.getHttpServer())
      .post('/api/auth/school/register')
      .send({ schoolName: 'X', slug: 'school2', city: '', schoolPhone: 'abc', adminName: '', adminEmail: 'no', password: 'short' })
      .expect(400);
    expect(res.body.message).toBe('Please check the highlighted fields.');
    expect(res.body.errors.map((e: { field: string }) => e.field)).toEqual(
      expect.arrayContaining(['schoolName', 'slug', 'city', 'schoolPhone', 'adminName', 'adminEmail', 'password']),
    );
  });

  it('school addresses: letters only, reserved names refused, taken ones get letters-only suggestions', async () => {
    const server = app.getHttpServer();
    const check = (q: string) => request(server).get(`/api/public/schools/address-check?${q}`).expect(200);

    for (const bad of ['bright-future', 'school1', 'ab', 'bright future', 'brightfuture!']) {
      const r = await check(`address=${encodeURIComponent(bad)}`);
      expect(r.body.available).toBe(false);
      expect(r.body.message).toMatch(/letters only/);
    }
    expect((await check('address=admin')).body).toMatchObject({ available: false, message: expect.stringMatching(/reserved/) });
    expect((await check('address=brightfuture')).body).toMatchObject({ available: true, suggestions: [] });

    const base = { city: 'Lahore', schoolPhone: '0300 2222222', adminName: 'B F', password: 'Bright12345' };
    await request(server)
      .post('/api/auth/school/register')
      .send({ ...base, schoolName: 'Bright Future School', slug: 'BrightFuture', adminEmail: `bf-${email}` })
      .expect(201);

    // taken: suggestions are free, letters only, and built from the name and city
    const taken = await check('address=brightfuture&schoolName=Bright%20Future%20School&city=Lahore');
    expect(taken.body.available).toBe(false);
    expect(taken.body.message).toMatch(/already taken/);
    expect(taken.body.suggestions.length).toBeGreaterThan(0);
    for (const s of taken.body.suggestions) expect(s).toMatch(/^[a-z]{3,30}$/);
    expect(taken.body.suggestions).toContain('brightfutureschool');

    // registering a taken address: 409 on the slug field, with suggestions
    const dup = await request(server)
      .post('/api/auth/school/register')
      .send({ ...base, schoolName: 'Bright Future', slug: 'brightfuture', adminEmail: `bf2-${email}` })
      .expect(409);
    expect(dup.body.errors).toEqual([{ field: 'slug', message: expect.stringMatching(/already taken/) }]);
    expect(dup.body.suggestions.every((s: string) => /^[a-z]{3,30}$/.test(s))).toBe(true);

    // address lookup (public name only)
    const found = await request(server).get('/api/public/schools/BrightFuture').expect(200);
    expect(found.body).toEqual({ address: 'brightfuture', schoolName: 'Bright Future School' });
    await request(server).get('/api/public/schools/nosuchschool').expect(404);
    const domain = await prisma.school_domains.findFirst({ where: { domain: 'brightfuture.modernsms.org' } });
    expect(domain).toMatchObject({ is_primary: true, domain_type: 'subdomain' });
  });

  it('Super Admin onboarding workflow: approve, deactivate, activate, with backend status checks', async () => {
    const server = app.getHttpServer();
    const admin = { Authorization: `Bearer ${jwt.sign({ sub: adminId, kind: 'admin' }, { audience: SESSION.admin.audience })}` };
    const school = request.agent(server);
    await school
      .post('/api/auth/school/register')
      .send({ schoolName: 'Workflow School', slug: 'workflowschool', city: 'Karachi', schoolPhone: '0300 1111111', adminName: 'W A', adminEmail: `w-${email}`, password: 'Workflow12345' })
      .expect(201);
    await school
      .post('/api/auth/school/login')
      .send({ email: `w-${email}`, password: 'Workflow12345', schoolAddress: 'workflowschool' })
      .expect(200);
    const list = await request(server).get('/api/admin/schools?status=pending&search=Workflow').set(admin).expect(200);
    const id = list.body[0].id as string;
    const act = (action: string, body: object = {}) => request(server).post(`/api/admin/schools/${id}/${action}`).set(admin).send(body);

    await act('deactivate', { reason: 'x' }).expect(409); // not active yet
    await act('reject').expect(400); // reason required
    await act('approve').expect(200);
    await act('approve').expect(409); // already active
    await school.get('/api/school/dashboard').expect(200);

    await act('deactivate', { reason: 'Fees unpaid' }).expect(200);
    const blocked = await school.get('/api/school/dashboard').expect(403);
    expect(blocked.body.status).toBe('inactive');
    expect((await school.get('/api/school/status').expect(200)).body.reason).toBe('Fees unpaid');

    await act('activate').expect(200);
    await school.get('/api/school/dashboard').expect(200);

    const detail = await request(server).get(`/api/admin/schools/${id}`).set(admin).expect(200);
    expect(detail.body.history.map((h: { action: string }) => h.action)).toEqual([
      'school.activate',
      'school.deactivate',
      'school.approve',
      'school.registered',
    ]);
    await act('delete').expect(400); // unknown action
    await request(server).get('/api/admin/schools/not-a-uuid').set(admin).expect(400);
  });
});
