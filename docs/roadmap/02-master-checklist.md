# ModernSMS: master development checklist (single source of truth)

Findings behind this plan: [`01-audit-report.md`](01-audit-report.md). Decisions D1–D14 are in its section 9.

## How this checklist works

* **One task = one small change** that can be built, tested and approved on its own. When a task is authorised it is
  first broken into steps in chat; its row here is the contract.
* **Workflow per task:** Ready for Development → In Development → Testing → Completed – Awaiting Approval → (your OK)
  → Approved. A task becomes Approved **only after your explicit confirmation**.
* **Statuses:** Not Reviewed · Existing – Completed · Existing – Needs Improvement · Partially Implemented ·
  Not Implemented · Ready for Development · In Development · Testing · Changes Required ·
  Completed – Awaiting Approval · Approved.
* **Priorities:**
  * P0: blocks other work or is a security must;
  * P1: needed for a usable product;
  * P2: important, can follow;
  * P3: later / optional.
* **Fields:** each module has a header that gives Master tables, Tenant tables, Reusability, Security and Testing
  for all its tasks. A task row only repeats a field when it differs. This keeps the 18 required fields without
  repeating the same text on every row.
* **Test codes:**
  * U = unit;
  * I = integration against a real PostgreSQL;
  * E = API e2e (Supertest);
  * ISO = tenant-isolation test (two provisioned schools);
  * AZ = authorization-negative (no permission / wrong scope → 403);
  * V = validation-negative;
  * F = frontend component;
  * B = browser end-to-end;
  * P = performance.

  **Every task must also keep the whole existing suite green (regression).**
* **ID prefixes:**

  | Area | Prefixes |
  |---|---|
  | Architecture and quality | ARC architecture · SEC security · QA quality / testing · OPS deployment & operations |
  | Platform | SA Super Admin · ONB onboarding & tenant lifecycle · BIL platform billing |
  | Shared services | SH |
  | School Management System modules | USR users & RBAC · CFG configuration · ACD academics · HR staff · STD students & parents · ATT attendance · TT timetable · HW homework · EXM exams · FEE fees · ACC accounting · PAY payroll · COM communication · LIB · TRN · INV · CRT certificates · RPT reports · AUD audit & privacy |
  | Apps | TCH Teacher app · PAR Parent app |

---

## Part A: development sequence

### A.1 Stages (each stage needs the previous one)

| Stage | Goal | Tasks (in order) | Can run in parallel |
|---|---|---|---|
| **0. Ground rules** | Roadmap approved in principle; D1–D27 decided, D25 and D26 approved (2026-12-19). Only D13 (master change tracking) still needs approval, at ARC-040 | Review only | — |
| **1. Foundations** | Safe base for everything else | QA-000 → QA-001, ARC-001, ARC-002, ARC-003, SEC-001, SEC-002, SEC-010 | ARC-001/002/003 are independent |
| **2. Tenancy core** | A school schema can be created and reached safely | ARC-010 (spike) → ARC-011 → ARC-019 → ARC-012 → ARC-041 → ARC-013 → ARC-014 → ARC-015 → ARC-016 → ARC-017 → ARC-020 → ARC-007 → QA-005 → SEC-040 | ARC-007 (Redis/BullMQ) alongside ARC-013…016 |
| **3. Provisioning & tenant sign-in** | Approve → provisioned → owner signs in to their school | ONB-021 → ONB-030 → ONB-031 → ONB-032 → ONB-033 → ONB-034 → USR-001 → ONB-035 → USR-002 → ONB-038 | ONB-034 (admin UI) alongside USR-001 |
| **4. Platform completion (Phase 1 rest)** | Super Admin is production-ready | SA-010 → SA-011 → SA-014 → SA-015 → SA-040…SA-045 (impersonation); SA-051 → SA-050 → SH-020 → ONB-010 → USR-008; ARC-021; ONB-042; BIL-001 → BIL-007 → BIL-002 … BIL-006; SA-020, SA-021 | Billing (BIL) can run in parallel with **Stage 5**: different DB, different module |
| **5. School core (Phase 2a)** | A school can set itself up | ARC-030/031 + SH-050/051 → CFG-001 → USR-003/004/005 → ACD-001 → ACD-003 → ACD-004 → ACD-005 → ACD-006 → HR-001 → HR-002 → ACD-010 → ACD-011 → ACD-012 → CFG-007 | HR-001/002 alongside ACD-001…006 |
| **6. Students & parents (Phase 2b)** | Students enrolled, parents linked | SH-010 → SH-030 → STD-001 → STD-003 → STD-004 → STD-010 → STD-011 → STD-013 → STD-012 → STD-005 → STD-002 → STD-006 | — |
| **7. Daily operations (Phase 2c)** | Attendance, timetable, homework, communication | ATT-001 → ATT-002 → ATT-003 → ATT-005; TT-001 → TT-002 → TT-003; SH-023 → COM-001 → COM-002 → COM-003; HW-001 | ATT, TT and COM are independent of each other |
| **8. Academics results (Phase 2d)** | Exams, marks, report cards | EXM-001 → EXM-002 → EXM-005 → EXM-006 → SH-041 → EXM-008 → EXM-007 | Alongside Stage 9 |
| **9. Fees (Phase 2e)** | Fee structure → invoices → collection | FEE-001 → FEE-002 → FEE-003 → FEE-004 → FEE-005 → FEE-009 → FEE-006 → FEE-007 → FEE-008 | Alongside Stage 8 |
| **10. Mobile foundation + Teacher app (Phase 3)** | Teacher app (its own Expo app) | ARC-004 → SH-022 → TCH-001 … | Starts when Stages 5–7 are done; marks entry waits for Stage 8 |
| **11. Parent app (Phase 4)** | Parent app (its own Expo app) | ARC-032 → PAR-001 … | Needs STD-013, Stage 7, 8, 9 |
| **12. Secondary modules** | HR rest, payroll, accounting, library, transport, inventory, certificates, reports | Any order after their prerequisites (matrix A.2) | Mostly independent |
| **13. Go-live hardening** | Production | OPS-001…005, SEC-042, SEC-043, QA-030 | — |

### A.2 Module dependency matrix

✔ = the row module needs the column module first. Abbreviations:

| Code | Module | Code | Module |
|---|---|---|---|
| TEN | tenancy (ARC-010…020) | STD | students & parents |
| PRV | provisioning (ONB-030…035) | ATT | attendance |
| USR | users & RBAC | TT | timetable |
| CFG | configuration | HW | homework |
| ACD | academics | EXM | exams |
| HR | staff | FEE | fees |
| COM | communication | FIL | files (SH-030) |
| NOT | notification service (SH-023) | | |

| Module ↓ needs → | TEN | PRV | USR | CFG | ACD | HR | STD | FIL | NOT | ATT | TT | EXM | FEE |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| PRV (provisioning) | ✔ | | | | | | | | | | | | |
| USR (school RBAC) | ✔ | ✔ | | | | | | | | | | | |
| CFG (configuration) | ✔ | ✔ | ✔ | | | | | ✔ (logo) | | | | | |
| ACD (sessions, classes, subjects) | ✔ | ✔ | ✔ | ✔ | | | | | | | | | |
| HR (staff, teachers) | ✔ | ✔ | ✔ | ✔ | | | | ✔ (docs, P2) | | | | | |
| ACD teacher assignment | ✔ | | ✔ | | ✔ | ✔ | | | | | | | |
| STD (students, parents) | ✔ | | ✔ | ✔ | ✔ | | | ✔ | | | | | |
| ATT (attendance) | | | ✔ | | ✔ | ✔ | ✔ | | (absence alerts) | | | | |
| TT (timetable) | | | ✔ | | ✔ | ✔ | | | | | | | |
| HW (homework) | | | ✔ | | ✔ | ✔ | ✔ | ✔ | ✔ | | | | |
| EXM (exams, results) | | | ✔ | | ✔ | ✔ | ✔ | | | | (schedule rooms) | | |
| FEE (fees) | | | ✔ | ✔ | ✔ | | ✔ | | (reminders) | | | | |
| ACC (accounting) | | | ✔ | ✔ | | | | | | | | | ✔ (auto journals) |
| PAY (payroll) | | | ✔ | | | ✔ | | ✔ | | | | | |
| COM (announcements, messages) | | | ✔ | | ✔ | | ✔ | | ✔ | | | | |
| LIB / TRN / INV | | | ✔ | ✔ | | ✔ | ✔ | | | | | | (TRN fee) |
| CRT (certificates) | | | ✔ | | ✔ | | ✔ | ✔ | | | | | |
| TCH (Teacher app) | ✔ | | ✔ | | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | |
| PAR (Parent app) | ✔ | | ✔ | | ✔ | | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ |
| BIL (platform billing) | ✔ (usage job) | ✔ | | | | | | ✔ (proof) | | | | | |

---

## Part B: Phase 1: foundations, Super Admin and onboarding

### B.1 Foundations (ARC, QA)

**Master tables:** — · **Tenant tables:** — · **Reusability:** these become the shared base for every module ·
**Security:** no secrets in logs or errors · **Testing:** U + E unless stated.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| QA-000 | Source control | `git init`, first commit on `main`, push to the new repository you create (D15). You give me the remote URL; I never push without your OK | Missing | P0 | your remote URL | — | — | First commit pushed; no `.env` or secrets committed (checked) | Not Implemented |
| QA-001 | CI | GitHub Actions: install, lint, tsc, unit, API e2e with a PostgreSQL service, build all 3 apps | Missing | P1 | QA-000 | — | — | A PR with a failing test is red; `main` is green | Not Implemented |
| QA-002 | Unit tests | Unit-test setup for API services (Vitest already present) + first tests for `school-address.ts`, `lockout.util.ts`, `school-status.ts` | Partial (e2e only) | P1 | — | — | — | Tests run in CI; pure functions 100% covered | Not Implemented |
| ARC-001 | Config | Validate env at start-up with Zod (`DATABASE_URL`, `JWT_SECRET` ≥ 32 chars, `COOKIE_SECURE`, origins, root domain); fail fast with a clear message | Partial | P1 | — | `config/env.schema.ts`, `ConfigModule.validate` | — | API refuses to start with a missing or weak secret (U) | Not Implemented |
| ARC-002 | Errors | One global exception filter: keeps `{message, errors[]}`, adds `code` + `requestId`, maps Prisma P2002 / P2025, never leaks stack or SQL | Partial | P1 | — | `common/errors/` | web/admin `utils/errors.ts` reads `code` | Unknown error → 500 with requestId only (E); existing e2e still pass | Not Implemented |
| ARC-003 | Logging | Structured JSON logs (request id, tenant id, user id, latency); redact cookies, auth headers, passwords, CNIC, B-Form | Missing | P1 | ARC-002 | logger module | — | A sign-in request logs no password or token (U on redaction) | Not Implemented |
| ARC-004 | API versioning | `/api/v1/...` via Nest versioning; web/admin proxies switched; no unversioned routes remain | Missing | P1 (before TCH) | — | `enableVersioning` | proxy rewrites | All e2e pass on `/api/v1` | Not Implemented |
| ARC-006 | Conventions | Write `docs/api-conventions.md`: naming, pagination (`page`, `pageSize` ≤ 100), filters, error shape, dates (ISO, UTC + school timezone), money (decimal strings) | Missing | P1 | — | — | — | Document approved by you | Not Implemented |
| ARC-007 | Jobs | Redis + BullMQ in docker-compose; `JobsModule` with retries, backoff and failure recording; `setup_jobs` stays the durable record for tenant infrastructure jobs | Missing | P0 | — | `jobs/` | — | A test job retries 3× then is marked failed (I) | Not Implemented |
| ARC-008 | Health | Readiness: master DB, Redis, one shared DB | Partial (`/health`) | P2 | ARC-007 | `health.service.ts` | — | `/health/ready` 503 when Redis is down (E) | Not Implemented |
| ARC-030 | Shared package | `packages/shared`: Zod schemas, types and constants shared by API and apps; move the address rule, error shape and login schemas there first | Missing (duplicated) | P1 | — | imports updated | imports updated | No duplicated rule left (grep); all tests pass | Not Implemented |
| ARC-032 | Shared mobile code | `packages/mobile-core`: move the generic parts of the Teacher app (API client, session storage, school address entry, push registration, UI kit) so the Parent app reuses them; API checks the token `app` claim on `/v1/teacher/*` and `/v1/parent/*` | Missing | P1 (start of Phase 4) | TCH-002 | `app` claim guard | both apps import it | Teacher-app token on a parent route → 403 (AZ); same person signs in to both apps (E) | Not Implemented |
| ARC-031 | Shared UI | `packages/ui`: shadcn primitives, `states`, `form-field`, `status-badge` from web/admin (no copies left) | Missing (duplicated) | P1 | ARC-030 | — | both apps import it | Both apps build; visuals unchanged (B smoke) | Not Implemented |
| ARC-040 | Master migrations | Numbered master change files + `schema_changes` record + apply script used locally, in CI and on deploy (D13) | Partial (manual) | P1 | QA-000 | script | — | Fresh DB = `master_schema.sql`, and the changes applied give the same catalog (I) | Not Implemented |

### B.2 Tenancy core (ARC): the critical path

**Master tables:** schools, school_domains, shared_databases, school_schemas, school_lookup, database_capacity ·
**Tenant tables:** all (template) · **Reusability:** `TenantDbService` is used by every Phase 2 module, every job and
both mobile apps' APIs; nothing else may open a tenant connection · **Security:** T1–T8 of `security_review.md` ·
**Testing:** I + ISO mandatory.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| ARC-010 | Spike | Prove the tenant data access approach. Load `tenant_schema.sql` into 2 schemas, generate a tenant Prisma client, and run queries inside `$transaction` with `SET LOCAL ROLE` / `search_path`. Report on: unqualified table names, generated columns, triggers, `app.current_user_id`, and 200 concurrent mixed-school requests with no mixing | Missing | P0 | — | throw-away branch | — | Written result + numbers; if Prisma cannot do it, a recommended alternative. **No production code.** | Not Implemented |
| ARC-011 | Decision | D1 decided (shared `sms_app` + `SET LOCAL ROLE`): update `security_review.md` T4/T5 and §5 (impersonation replaces read-only break-glass, D27) + `database_final/README.md` | Planned | P0 | ARC-010 | — | — | Docs match the chosen model | Not Implemented |
| ARC-012 | DB roles | Create `sms_app` (login, `NOINHERIT`, no rights of its own) and `sms_provisioner` (CREATEROLE in shared DBs); dev init script; the app never uses the superuser for tenant data | Planned | P0 | ARC-011 | SQL init script | — | `sms_app` alone cannot read any school table; after `SET ROLE sms_<code>` only that school (ISO) | Not Implemented |
| ARC-041 | Dev shared DB | Dev / test: create `sms_shared_01` in compose, register a `shared_databases` row (secret ref only) | Missing | P0 | ARC-012 | script | — | `database_capacity` shows 1 DB with 400 free | Not Implemented |
| ARC-013 | Tenant client | Generate the tenant data client (from ARC-010 result) into its own folder; script to regenerate after tenant migrations | Missing | P0 | ARC-010 | `tenant-db/` | — | Types compile; regenerate is one command | Not Implemented |
| ARC-014 | Resolution | `TenantResolver`: host from `X-Forwarded-Host` (trusted proxy only) → `school_lookup`; reject unknown, unverified or inactive domains; short cache keyed by host | Partial (web proxy only) | P0 | ARC-013 | `tenancy/tenant-resolver.ts`; web proxy forwards host | `next.config.ts` adds header | Spoofed header from an untrusted IP is ignored (E); unknown host → 404 | Not Implemented |
| ARC-015 | Context | `TenantContext` on AsyncLocalStorage: tenantId, tenantCode, schema, role, userId, requestId; throws if read outside a tenant request | Missing | P0 | ARC-014 | `tenancy/tenant-context.ts` | — | Context is not shared across 100 concurrent requests (I) | Not Implemented |
| ARC-016 | DB access | `TenantDbService.run(fn)`: one transaction, `SET LOCAL ROLE` / `search_path` / `app.current_user_id`; identifiers only from `school_schemas` (regex-checked + quoted); never from input | Missing | P0 | ARC-015 | `tenancy/tenant-db.service.ts` | — | ISO: role A + query on B's table → permission denied; triggers record the actor (I) | Not Implemented |
| ARC-017 | Guard | `TenantGuard`: tenant resolved; `schools.status = active`; `school_schemas.status = ready`; token `tid` = resolved tenant (T2/T3) | Partial (`ActiveSchoolGuard`) | P0 | ARC-016 | guard + decorator `@TenantRoute()` | — | Token of school A on host B → 401 (ISO); inactive school → 403 `SCHOOL_NOT_ACTIVE` | Not Implemented |
| ARC-018 | Jobs context | `runInTenant(tenantId, fn)` and `forEachTenant(fn)` for BullMQ workers, using the same `TenantDbService` (T6) | Missing | P1 | ARC-016, ARC-007 | `tenancy/tenant-jobs.ts` | — | A job for school A cannot write to B (ISO) | Not Implemented |
| ARC-019 | Tenant schema change | D26 (approved): `users.email` NOT NULL; `uq_users_phone` → non-unique index. Update `tenant_schema.sql`, DBML, documentation, ERD; re-run the tenant behaviour tests in 2 schemas | Planned | P0 | — | — | — | Template loads; user without e-mail rejected; two users may share a phone (I) | Not Implemented |
| ARC-020 | Permissions catalogue | One versioned catalogue in code (school + platform keys, `is_sensitive`, default role grants); sync function used by provisioning and migrations | Missing | P0 | — | `identity/permissions.catalog.ts` | — | Sync is idempotent; keys match the `ck_permissions_key` pattern (U + I) | Not Implemented |
| ARC-021 | Tenant migrations | Migration runner over `school_schemas` (status `ready`): per-school transaction, `migrating` status, version mirrored to master, waves, stop on first failure | Planned | P1 | ARC-016, ARC-018 | `tenancy/migrations/` | admin: per-school schema version | Two schools migrated; a failing file rolls back only that school (I) | Not Implemented |
| ARC-022 | Drift check | CI: migrations from zero produce the same catalog as `tenant_schema.sql` | Planned | P2 | ARC-021, QA-001 | script | — | CI fails on drift | Not Implemented |
| QA-005 | Test tenants | Test helper that provisions 2 throw-away schools in the test DB, plus factories for tenant rows | Missing | P0 | ONB-031 | `test/tenancy.helper.ts` | — | Used by every tenant e2e test | Not Implemented |

### B.3 Onboarding, provisioning and tenant lifecycle (ONB)

**Master tables:** schools, school_accounts, school_domains, setup_jobs, school_schemas, audit_logs, backups ·
**Tenant tables:** school, branding, branches, settings, app_features, roles, permissions, role_permissions, users,
user_roles, migrations · **Reusability:** the provisioning steps are BullMQ jobs, reused by retry, migration and the
test helper · **Security:** the provisioning role is never used by request handlers; every step is audited ·
**Testing:** U + I + E, ISO where a schema is touched.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| ONB-001 | Audit | Audit registration, approval, address, sign-in | — | P0 | — | — | — | `01-audit-report.md` §1, §6 | Completed – Awaiting Approval |
| ONB-002 | Registration | Registration with letters-only address, live check, suggestions | Done | — | — | `POST /auth/school/register`, `GET /public/schools/address-check` | `/register` | e2e + browser checked | Existing – Completed |
| ONB-003 | Approval | Approve / reject / activate / deactivate with reasons and history | Done | — | — | `POST /admin/schools/:id/:action` | admin dashboard | e2e tested | Existing – Completed |
| ONB-004 | Status enforcement | Backend refuses the dashboard unless active | Done (master routes) | — | — | `ActiveSchoolGuard` | status page | e2e tested; extended by ARC-017 | Existing – Completed |
| ONB-005 | School sign-in | Sign-in on the school's own address, wrong school refused | Done | — | — | `POST /auth/school/login` | `<address>/login` | e2e + browser | Existing – Needs Improvement (ONB-035, SA-014) |
| ONB-021 | Registration | Make the phone number required (the tenant `users.phone` is mandatory); validate the Pakistani / E.164 format; ask existing pending schools for a phone before approval | Partial | P0 | — | DTO + service | register form | Registration without a phone → 400 (V) | Not Implemented |
| ONB-030 | Provisioning | Job `create_schema`: pick a DB from `database_capacity`, then create the owner/login roles, the schema, the template load, the grants and the append-only REVOKEs in one transaction; write `school_schemas`; idempotent and retryable | Planned | P0 | ARC-012, ARC-041, ARC-007 | `tenancy/provisioning/create-schema.job.ts` | — | Run twice → same result; a failure leaves nothing behind (I); ISO between 2 new schools | Not Implemented |
| ONB-031 | Provisioning | Job `seed_defaults`, minimal set only: `school` (from `schools`), `branding`, main `branches`, permission catalogue, system roles + grants, default `settings`, `app_features`. Each later module adds its own seed | Planned | P0 | ONB-030, ARC-020 | `seed-defaults.job.ts` | — | Seed is idempotent; versions recorded (I) | Not Implemented |
| ONB-032 | Provisioning | Create the tenant owner user from `school_accounts` (same name, e-mail, phone, password hash), role `school-owner` (D4 decided) | Planned | P0 | ONB-031, ARC-019 | in `seed_defaults` | — | Owner exists with all school permissions; can sign in with the same password (I) | Not Implemented |
| ONB-033 | Lifecycle | Approve → `provisioning` (jobs queued) → `active` when the jobs succeed; failure keeps `provisioning`, recorded in `setup_jobs`; action `retry-provisioning`; `audit_logs` `tenant.provisioned` | Partial (approve → active) | P0 | ONB-032 | `school-status.ts` TRANSITIONS, `admin-schools.service.ts` | — | e2e: approve → provisioned → active; a forced failure → retry works | Not Implemented |
| ONB-034 | Admin UI | Show provisioning progress and errors, a Retry button, and the schema/DB name in school details | Missing | P0 | ONB-033 | `GET /admin/schools/:id` adds jobs | admin dialog | B: retry visible only on failure | Not Implemented |
| ONB-035 | Tenant sign-in | School address sign-in authenticates against the tenant `users` (e-mail + password) once the schema is `ready`, and against `school_accounts` before that; token has `sid` + `tid` | Partial | P0 | USR-001, ARC-017 | `identity/tenant-auth.service.ts` | login form unchanged (e-mail) | Owner signs in after provisioning (E); same account on another address → 401 (ISO) | Not Implemented |
| ONB-038 | E2E | Full flow test: register → approve → provisioned → owner signs in → dashboard; plus reject and deactivate paths | Partial | P0 | ONB-035 | e2e | — | Green in CI | Not Implemented |
| ONB-010 | Verification | E-mail verification of the registration contact before it reaches the approval queue (D5); proposed table `school_account_tokens` (needs approval) | Missing | P1 | SH-020, D5 | `POST /auth/school/verify-email` | "check your e-mail" screen | An unverified school is not in the pending list (E); the token is single-use and expires | Not Implemented |
| ONB-011 | Anti-bot | Honeypot field + optional CAPTCHA (D5) | Missing | P2 | ONB-010 | — | register form | A bot submission is rejected (E) | Not Implemented |
| ONB-036 | Configuration | First-sign-in setup wizard (profile, logo, academic session, timezone) → `onboarding_status = completed` | Planned | P1 | CFG-001, ACD-001 | — | wizard | Wizard reappears until completed (B) | Not Implemented |
| ONB-037 | School management | Super Admin edits a school's name, contact and city (+ audit); address change moves the `school_domains` primary | Missing | P2 | SA-011 | `PATCH /admin/schools/:id` | edit dialog | Change visible in history (E) | Not Implemented |
| ONB-040 | Lifecycle | Suspend / resume (billing reason) distinct from deactivate; maintenance page on suspended schools | Planned | P2 | ARC-017 | transitions | school status page | Suspended → 403 on all tenant routes (E) | Not Implemented |
| ONB-041 | Lifecycle | Archive (read-only, export first) and drop the schema after a retention window, with a backup first | Planned | P3 | ONB-042 | jobs | admin | Archived school cannot sign in; data restorable (I) | Not Implemented |
| ONB-042 | Backup | Per-school `pg_dump --schema` job to private storage, `backups` row, restore script; restore drill documented | Planned | P1 (go-live) | ARC-018, SH-030 | jobs | admin: last backup | Restore into a new schema matches row counts (I) | Not Implemented |
| ONB-043 | Lifecycle | Move a school to another shared DB (`move_schema`) | Planned | P3 | ONB-042 | job | admin | Row counts equal after move (I) | Not Implemented |

### B.4 Super Admin (SA)

**Master tables:** admins, admin_roles, admin_permissions, admin_role_permissions, admin_user_roles, admin_sessions,
admin_otp_codes, admin_logins, audit_logs, settings, announcements, tickets, ticket_messages · **Tenant tables:** — ·
**Reusability:** `PermissionGuard` + `@RequirePermission` are shared with the school RBAC (USR-001); the data table
and dialogs come from `packages/ui` · **Security:** least privilege; 2FA for Super Admin; every change audited ·
**Testing:** U + E + AZ.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| SA-001 | Audit | Audit admin auth, RBAC, dashboard | — | P0 | — | — | — | `01-audit-report.md` | Completed – Awaiting Approval |
| SA-002 | Dashboard | Schools dashboard: counts, pending queue, table, detail, actions | Done | — | — | `/admin/schools*` | admin app | e2e + browser | Existing – Completed |
| SA-003 | Sign-in | Admin sign-in with lockout and attempt log | Done | — | — | `/auth/admin/*` | admin login | e2e | Existing – Needs Improvement (SA-014, SA-015) |
| SA-010 | RBAC | Seed platform permissions (`schools.view`, `schools.approve`, `subscriptions.activate`, `payments.record`, `payments.verify`, `admins.manage`, `audit.view` …) and roles super_admin / support / billing | Planned (0 rows) | P1 | ARC-020 | seed script | — | Seed idempotent (I) | Not Implemented |
| SA-011 | RBAC | `AdminPermissionGuard` + `@RequirePermission` on every admin route; `me` returns permissions; sign-in allowed for any active admin with a role | Problem | P1 | SA-010 | guard | hide actions without permission | support role: approve → 403 (AZ) | Not Implemented |
| SA-012 | Admin users | API: list, invite (one-time link), disable, assign roles; the last Super Admin cannot be removed | Missing | P2 | SA-011, SH-020 | `/admin/admins*` | — | Disabling an admin ends their sessions (E) | Not Implemented |
| SA-013 | Admin users | Admin users screen | Missing | P2 | SA-012 | — | page + dialogs | B | Not Implemented |
| SA-014 | Sessions | Server-side sessions: `sid` in JWT, `admin_sessions` row (token hash), checked by the strategy, revoked on sign-out; "sign out everywhere" | Planned | P1 | — | `SessionService`, strategy | — | Token reused after sign-out → 401 (E) | Not Implemented |
| SA-015 | 2FA | Authenticator-app (TOTP) second step, **mandatory for Super Admins** (D22): enrolment with QR code, TOTP secret encrypted via `SecretsService`, one-time recovery codes (hashed), attempts limited | Planned | P1 | SA-014, SA-051 | `/auth/admin/2fa/*` | enrolment + code step | Wrong code 5× → locked (E); code reuse in the same window refused (U) | Not Implemented |
| SA-016 | Password | Change password; reset by e-mail link | Missing | P2 | SH-020 | — | screens | Old sessions revoked after reset (E) | Not Implemented |
| SA-020 | Dashboard | Platform KPIs: schools by status, provisioning failures, pending activations, total students/teachers (from `school_usage`) | Partial | P2 | BIL-007 | `/admin/dashboard` | cards | Numbers match the DB (E) | Not Implemented |
| SA-021 | Audit | Audit log viewer (filter by school, admin, action, date; paginated) | Missing | P2 | SA-011 | `/admin/audit` | page | Needs `audit.view` (AZ) | Not Implemented |
| SA-022 | Ops | Platform announcements to schools | Planned | P3 | SA-011 | `/admin/announcements` | page | Shown in the school app | Not Implemented |
| SA-023 | Ops | Support tickets (school creates, admin replies) | Planned | P3 | SA-011, USR-001 | `/admin/tickets`, `/v1/school/tickets` | both apps | Each school sees only its own tickets (ISO) | Not Implemented |
| SA-024 | Ops | Platform settings screen (registration open/closed, trial days) | Planned | P3 | SA-011 | `/admin/settings` | page | Closing registration blocks `register` (E) | Not Implemented |
| SA-030 | Reports | Platform reports: registrations per month, active schools, revenue (verified payments), usage trend; CSV export | Missing | P2 | BIL-005, SH-040 | `/admin/reports/*` | page | Totals reconcile with `payments` (I) | Not Implemented |
| SA-040 | Impersonation | Permission `schools.impersonate`; start endpoint: needs a TOTP check within 15 minutes and a mandatory reason; issues a 30-minute, non-refreshable school session with `imp` claim, and a one-time sign-in link on the school address (D27) | Missing | P1 | SA-015, ONB-035, ARC-017 | `POST /admin/schools/:id/impersonate` | — | No permission → 403 (AZ); no recent TOTP → 403; link single-use and expires in 60 s (E) | Not Implemented |
| SA-041 | Impersonation | Admin UI: "Sign in as…" on a school (pick a user, reason) and a list of active support sessions with "End" | Missing | P1 | SA-040 | `GET/DELETE /admin/impersonations` | dialog + list | B | Not Implemented |
| SA-042 | Impersonation | School app banner "Support session as … End session"; ending returns to the admin app | Missing | P1 | SA-040 | `POST /v1/school/impersonation/end` | banner | Banner always visible during the session (F) | Not Implemented |
| SA-043 | Impersonation | Guard rules while impersonating: block password / e-mail / sign-in changes, owner creation or removal, sensitive-data reads and bulk deletes; sessions end when the admin signs out or is disabled, or the school is deactivated | Missing | P1 | SA-040, USR-001 | `ImpersonationGuard` + `@NotWhileImpersonating()` | — | Each blocked action → 403 (AZ) | Not Implemented |
| SA-044 | Impersonation | Audit: master `tenant.impersonation.start/end`; every tenant write during the session carries `impersonated_by` + reason in tenant `audit_logs` metadata | Missing | P1 | SA-040, SH-010 | audit writers | — | A change made while impersonating shows the admin in the tenant audit (I) | Not Implemented |
| SA-045 | Impersonation | School owner sees "Support access" history (who, when, reason, duration) | Missing | P2 | SA-044 | `GET /v1/school/support-access` | settings page | Only the school's own sessions listed (ISO) | Not Implemented |
| SA-050 | E-mail settings | Super Admin e-mail server settings (SMTP host, port, TLS mode, user, password, sender name / address) in the admin dashboard; password write-only; "send test e-mail"; changes audited (D6) | Missing | P1 | SA-011, SA-051 | `GET/PUT /admin/settings/email`, `POST /admin/settings/email/test` | settings page | Password never returned by the API (E); wrong settings → clear error from the test (E) | Not Implemented |
| SA-051 | Secrets | `SecretsService` + master table `secrets` (D25, approved): AES-256-GCM with a server-held master key, key versioning, values never returned; `integrations.configuration_secret_ref` points to it | Planned | P1 | ARC-001 | `common/secrets` | — | Ciphertext only in the DB (I); wrong key → fails to start (U) | Not Implemented |

### B.5 Platform billing (BIL): optional for launch, needed for revenue

**Master tables:** plans, plan_features, subscriptions, invoices, invoice_lines, payments, school_usage, billing_preview,
pending_activations, current_subscriptions · **Tenant tables:** `billable_counts` (view, read by job) ·
**Reusability:** money / format helpers shared with the school fees module · **Security:** separation of duties
(record vs verify); verified payments immutable (DB) · **Testing:** U + I + E + AZ.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| BIL-001 | Plans | Plans CRUD (flat / per_user, features, limits); a price change never alters existing subscriptions | Planned | P1 | SA-011 | `/admin/plans` | page | Trigger copy verified (I) | Not Implemented |
| BIL-002 | Subscriptions | Free trial on approval: a `trialing` subscription is created when the Super Admin approves a school; trial length from platform settings (default 30 days) (D11). Admins can also create pending subscriptions by hand | Planned | P1 | BIL-001, ONB-033 | `/admin/schools/:id/subscriptions` | detail tab | Approval creates exactly one trial; one live subscription per school (DB) (I) | Not Implemented |
| BIL-003 | Invoices | Draft / issue an invoice; per_user lines from `school_usage` | Planned | P1 | BIL-002, BIL-007 | `/admin/invoices` | page | Lines locked after issue (I) | Not Implemented |
| BIL-004 | Payments | Record an offline payment with a proof file | Planned | P1 | BIL-003, SH-030 | `/admin/payments` | form | Needs `payments.record` (AZ) | Not Implemented |
| BIL-005 | Payments | Verify a payment (preferably a different admin) | Planned | P1 | BIL-004 | `/admin/payments/:id/verify` | button | The recorder cannot verify their own payment (E) | Not Implemented |
| BIL-006 | Activation | Pending activations worklist → activate a subscription | Planned | P1 | BIL-005 | `/admin/activations` | page | DB CHECK satisfied; audited | Not Implemented |
| BIL-007 | Usage | Daily job: each school's `billable_counts` → `school_usage` | Planned | P1 | ARC-018 | job | — | 2 schools counted separately (ISO) | Not Implemented |
| BIL-008 | Renewal | Reminder list + grace_period → suspended (ONB-040) | Planned | P2 | BIL-006, ONB-040 | job | — | An overdue school is suspended after the grace period (I) | Not Implemented |
| BIL-009 | Limits | Enforce plan `max_students` / `max_teachers` when creating students / teachers | Planned | P2 | BIL-002, STD-001 | tenant service check | message | The 101st student on a 100-limit plan → 403 (E) | Not Implemented |
| BIL-010 | School side | School sees its plan, invoices, payment status; uploads proof | Missing | P2 | BIL-004 | `/v1/school/billing` | page | Sees only its own invoices (ISO) | Not Implemented |
| BIL-011 | Preview | Billing preview screen | Planned | P2 | BIL-007 | `/admin/billing-preview` | page | Matches the view (I) | Not Implemented |

### B.6 Shared services (SH)

**Reusability:** each service is built once, used by all modules and both apps · **Security:** tenant prefix for
files and cache keys (T7/T8) · **Testing:** U + I.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| SH-001 | Lists | Shared pagination / sort / filter DTO + helper | Missing | P1 | ARC-030 | `common/pagination` | `useListQuery` hook | Over-max pageSize → 400 (V) | Not Implemented |
| SH-010 | Audit | Tenant audit writer (tenant `audit_logs`, actor from context); same API as the master `AuditService` | Planned | P0 (Phase 2) | ARC-016 | `tenancy/tenant-audit.service.ts` | — | Append-only enforced (I) | Not Implemented |
| SH-020 | E-mail | E-mail service: SMTP transport using the settings from SA-050 (password via `SecretsService`), templates, BullMQ queue, retries, dev catcher (Mailpit) (D6) | Missing | P1 | ARC-007, SA-050 | `shared-services/email` | — | Mail visible in Mailpit; failure retried (I) | Not Implemented |
| SH-021 | SMS | SMS adapter (local gateway). **Postponed: no SMS integration for now (decided 2026-12-19).** Kept here so the functionality is not silently dropped | Missing | P3 | D6 | `shared-services/sms` | — | Mock in tests | Not Implemented (postponed) |
| SH-022 | Push | Expo push sender using tenant `devices`; prune invalid tokens | Missing | P1 (Phase 3) | ARC-018 | `shared-services/push` | — | Invalid token deactivated (I) | Not Implemented |
| SH-023 | Notifications | Orchestrator: template + preferences → channels (in-app, push, e-mail; no SMS for now) → `delivery_logs` | Planned | P1 | SH-020, SH-022 | `shared-services/notifications` | — | Respects preferences (U) | Not Implemented |
| SH-030 | Files | SeaweedFS (S3 API): tenant prefix `schools/<tenant_id>/…`, MIME sniffing, size limits, `files` rows, short-lived signed URLs; `storage_path` never from client | Missing | P1 | ARC-016 | `shared-services/files` | upload component | Path traversal / wrong MIME rejected (V); school A cannot sign B's file (ISO) | Not Implemented |
| SH-031 | Files | Antivirus scan before a file is available | Missing | P3 | SH-030 | ClamAV worker | — | EICAR file rejected | Not Implemented |
| SH-040 | Exports | Export service (CSV/XLSX), `exports` rows with expiry, permission `reports.export`, sensitive columns masked | Planned | P2 | SH-030 | `shared-services/exports` | export button | B-Form masked unless permitted (AZ) | Not Implemented |
| SH-041 | PDF | PDF generation (receipts, report cards, payslips, certificates) from templates | Missing | P1 | SH-030 | `shared-services/pdf` | — | Golden-file test (U) | Not Implemented |
| SH-050 | UI | Data table (server pagination, filters), form builder pattern, confirm dialog, `<Can permission>` | Partial (admin table) | P1 | ARC-031 | — | `packages/ui` | F tests | Not Implemented |
| SH-051 | UI | School app shell: permission-driven sidebar, branch switcher, session year switcher | Missing | P0 (Phase 2) | USR-002, SH-050 | — | `apps/web` layout | Menu hides items without permission (F) | Not Implemented |

---

## Part C: Phase 2: School Management System

All Phase 2 endpoints live under `/api/v1/school/...`. They are protected by `TenantGuard` (ARC-017) +
`PermissionGuard` (USR-001), use `TenantDbService` (ARC-016), and write `audit_logs` for every create, update and
delete (SH-010). **Default tests for every task:** U (service rules) + E (happy path) + AZ (missing permission) +
V (bad input) + ISO (other school's ids → 404). A UI task adds F; key flows add B.

### C.1 Users and RBAC (USR)

**Tenant tables:** users, roles, permissions, role_permissions, user_roles, user_permissions, user_branches,
login_sessions, otp_codes, devices · **Reusability:** `AccessScopeService` (branch / teacher / guardian scopes) is
the single place for data scoping · **Security:** deny wins; time-bound roles; sensitive permissions flagged;
lockout; hashed OTPs with attempt limits.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| USR-001 | Auth & RBAC | Tenant auth service (password check, lockout, `login_sessions`, `sid`) + `PermissionGuard` (user deny → role grants within validity → default deny) + branch scope | Planned | P0 | ARC-017, ONB-031 | `identity/` | — | Deny overrides role (U); expired role ignored (U) | Not Implemented |
| USR-002 | Auth & RBAC | `GET /v1/school/me` with effective permissions and branches | Missing | P0 | USR-001 | endpoint | auth hook | — | Not Implemented |
| USR-003 | Users | Staff user list / invite by e-mail link (e-mail mandatory, D18) / deactivate (sessions revoked) | Planned | P1 | USR-002, SH-020 | `/users` | users page | User without e-mail rejected (V); deactivated user's token → 401 (E) | Not Implemented |
| USR-004 | Users | Accept invitation, set password | Planned | P1 | USR-003 | `/auth/school/invitations/:token` | page | Token single-use, expires (E) | Not Implemented |
| USR-005 | Roles | Roles: list, create custom, permission matrix; system roles not editable | Planned | P1 | USR-002 | `/roles` | matrix UI | Editing a system role → 403 (AZ) | Not Implemented |
| USR-006 | Roles | Per-user allow/deny with reason and expiry | Planned | P2 | USR-005 | `/users/:id/permissions` | dialog | Expired override ignored (U) | Not Implemented |
| USR-007 | Branches | User branch access (`user_branches`) | Planned | P2 | CFG-003 | `/users/:id/branches` | dialog | A branch-A user cannot list branch-B students (AZ) | Not Implemented |
| USR-008 | Password | Forgot / reset password by e-mail link (hashed single-use token, expiry, attempts limited); all sessions revoked after reset | Planned | P1 | SH-020 | `/auth/school/password/*` | screens | Used or expired link refused (E) | Not Implemented |
| USR-009 | Sessions | My sessions / devices; revoke | Planned | P2 | USR-001 | `/me/sessions` | page | Revoked session → 401 (E) | Not Implemented |

### C.2 School configuration (CFG)

**Tenant tables:** school, branding, app_settings, settings, app_features, branches, departments, files ·
**Master:** schools (name / timezone / currency kept in sync) · **Security:** `branding.custom_css` not rendered
unless sanitised (SEC-011).

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| CFG-001 | Profile | View/edit the school profile; sync name, timezone and currency to master `schools` in the same request (2 DBs: master update after tenant commit, retried by job if it fails) | Planned | P0 | USR-002, SH-051 | `/v1/school/profile` | settings page | Both DBs updated (I) | Not Implemented |
| CFG-002 | Branding | Logo upload + colours | Planned | P1 | SH-030 | `/branding` | page | Non-image upload rejected (V) | Not Implemented |
| CFG-003 | Branches | Branches CRUD (one main branch) | Planned | P1 | CFG-001 | `/branches` | page | Main branch cannot be deleted (E) | Not Implemented |
| CFG-004 | Departments | Departments CRUD | Planned | P1 | CFG-003 | `/departments` | page | — | Not Implemented |
| CFG-005 | Settings | Typed settings service by category (attendance, fees, exams …) used by modules | Planned | P1 | CFG-001 | `SettingsService` | — | Unknown key rejected (U) | Not Implemented |
| CFG-006 | Features | App feature toggles (parent/teacher app features) | Planned | P2 | CFG-005 | `/app-features` | page | Disabled feature → 403 in app API (E) | Not Implemented |
| CFG-007 | Setup | Setup checklist (session, classes, subjects, staff, students) on the dashboard | Missing | P1 | ACD-006, HR-001 | `/setup-status` | dashboard card | — | Not Implemented |

### C.3 Academic structure and teacher assignment (ACD)

**Tenant tables:** sessions, terms, classes, sections, subjects, class_subjects, teacher_subjects, holidays,
calendar_events, syllabus, topics, lesson_plans, staff_tasks, delegated_actions · **Reusability:** "current session"
resolver used by every session-dependent module.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| ACD-001 | Sessions | Academic sessions CRUD; exactly one current | Planned | P0 | CFG-001 | `/sessions` | page | Two current sessions impossible (I) | Not Implemented |
| ACD-002 | Terms | Terms within a session | Planned | P1 | ACD-001 | `/sessions/:id/terms` | page | Dates inside the session (V) | Not Implemented |
| ACD-003 | Classes | Classes CRUD (grade level −3…16) | Planned | P0 | ACD-001 | `/classes` | page | — | Not Implemented |
| ACD-004 | Sections | Sections per class and branch (capacity) | Planned | P0 | ACD-003, CFG-003 | `/classes/:id/sections` | page | Composite FK respected (I) | Not Implemented |
| ACD-005 | Subjects | Subjects CRUD | Planned | P0 | CFG-001 | `/subjects` | page | — | Not Implemented |
| ACD-006 | Subjects | Class subjects per session | Planned | P0 | ACD-003, ACD-005 | `/class-subjects` | page | — | Not Implemented |
| ACD-010 | Assignment | Teacher ↔ section/subject assignments | Planned | P0 | ACD-006, HR-002 | `/teacher-subjects` | page | Teacher not in branch → rejected (E) | Not Implemented |
| ACD-011 | Assignment | Class teacher per section | Planned | P0 | ACD-004, HR-002 | `/sections/:id/class-teacher` | page | — | Not Implemented |
| ACD-012 | Scope | Teacher scope in `AccessScopeService` (assigned sections/subjects + class teacher + active staff tasks) | Planned | P0 | ACD-010, ACD-011 | service | — | A teacher cannot read an unassigned section (AZ) | Not Implemented |
| ACD-007 | Calendar | Holidays and calendar events | Planned | P2 | ACD-001 | `/holidays`, `/events` | calendar | Attendance blocked on holidays (U) | Not Implemented |
| ACD-008 | Curriculum | Syllabus and topics | Planned | P3 | ACD-006 | `/syllabus` | page | — | Not Implemented |
| ACD-009 | Curriculum | Lesson plans | Planned | P3 | ACD-008 | `/lesson-plans` | page | — | Not Implemented |
| ACD-013 | Delegation | Staff tasks (temporary scope) + delegated actions log | Planned | P3 | ACD-012 | `/staff-tasks` | page | Scope ends at `end_at` (U) | Not Implemented |

### C.4 Staff and teachers (HR)

**Tenant tables:** employees, teachers, employee_documents, emergency_contacts, leave_types, leaves, leave_balances,
staff_attendance, appraisals · **Security:** CNIC is sensitive (`employees.cnic.view`), salary is never in HR
responses.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| HR-001 | Employees | Employee CRUD (branch, department, designation) + optional linked user account | Planned | P0 | CFG-004, USR-003 | `/employees` | list + form | CNIC hidden without permission (AZ) | Not Implemented |
| HR-002 | Teachers | Teacher profile on employee | Planned | P0 | HR-001 | `/employees/:id/teacher` | tab | Counted in `billable_counts` (I) | Not Implemented |
| HR-005 | Import | Bulk import employees (CSV, dry-run, rejects report) | Missing | P2 | HR-001 | `/employees/import` | wizard | Bad rows reported, good rows imported in one transaction (I) | Not Implemented |
| HR-003 | Documents | Employee documents | Planned | P2 | SH-030 | `/employees/:id/documents` | tab | — | Not Implemented |
| HR-004 | Contacts | Emergency contacts | Planned | P3 | HR-001 | — | tab | — | Not Implemented |
| HR-006 | Attendance | Staff attendance | Planned | P2 | HR-001 | `/staff-attendance` | page | — | Not Implemented |
| HR-007 | Leave | Leave types, applications, approval, balances | Planned | P2 | HR-001 | `/leaves` | pages | Balance cannot go negative (I) | Not Implemented |
| HR-008 | Appraisals | Appraisals | Planned | P3 | HR-001 | `/appraisals` | page | — | Not Implemented |

### C.5 Students, admissions, parents (STD)

**Tenant tables:** students, student_profiles, admissions, enrollments, promotions, transfers, student_status_history,
student_documents, parents, guardians, users, current_enrollments, student_list · **Security:** B-Form
(`students.bform.view`) and medical (`students.medical.view`) are separate sensitive permissions, excluded from lists
and exports, and reads of them are audited. Parent CNIC is sensitive. Parents never see other parents' data.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| STD-001 | Students | Student record CRUD + profile; B-Form and medical returned only with their permissions; plan limit hook | Planned | P0 | ACD-004, SH-010 | `/students` | form | Without permission the fields are absent (not empty) (AZ) | Not Implemented |
| STD-003 | Enrollment | Enroll into session / class / section (one active enrollment per session) | Planned | P0 | STD-001 | `/students/:id/enrollments` | dialog | Composite FKs (I) | Not Implemented |
| STD-004 | List | Student list with filters (`student_list` view), teacher-scoped for teachers | Planned | P0 | STD-003, ACD-012 | `GET /students` | data table | Teacher sees only their sections (AZ) | Not Implemented |
| STD-010 | Parents | Parents CRUD (CNIC sensitive) | Planned | P0 | STD-001 | `/parents` | form | — | Not Implemented |
| STD-011 | Guardians | Link guardian ↔ student with flags and approval (`access_status`) | Planned | P0 | STD-010 | `/students/:id/guardians` | tab | Unapproved link grants nothing (U) | Not Implemented |
| STD-013 | Scope | Guardian scope in `AccessScopeService` (approved links + per-link flags) | Planned | P0 | STD-011 | service | — | Parent → other child's id → 404 (AZ/ISO) | Not Implemented |
| STD-012 | Parent accounts | Create / invite the parent `users` account by e-mail link (e-mail mandatory, D18; role `parent`) | Planned | P1 | STD-011, USR-003 | `/parents/:id/account` | button | One user can be parent and staff (I) | Not Implemented |
| STD-005 | Import | Bulk student + parent import (CSV, dry-run, rejects) | Missing | P1 | STD-011 | `/students/import` | wizard | 1 000 rows < 30 s (P) | Not Implemented |
| STD-002 | Admissions | Admission workflow (applied → approved → enrolled) | Planned | P1 | STD-003 | `/admissions` | pages | — | Not Implemented |
| STD-006 | Status | Withdraw / reactivate with history (trigger-recorded actor) | Planned | P1 | STD-003 | `/students/:id/status` | dialog | History row has the actor (I) | Not Implemented |
| STD-007 | Promotion | End-of-session bulk promotion | Planned | P2 | STD-003, ACD-001 | `/promotions` | wizard | Re-run is idempotent (I) | Not Implemented |
| STD-008 | Transfers | Transfer in / out | Planned | P2 | STD-006 | `/transfers` | pages | — | Not Implemented |
| STD-009 | Documents | Student documents (`visible_to_parent`) | Planned | P2 | SH-030 | `/students/:id/documents` | tab | — | Not Implemented |

### C.6 Attendance (ATT)

**Tenant tables:** attendance_sheets, attendance, attendance_periods, period_attendance, attendance_corrections,
attendance_settings · **Reusability:** the same API serves the web and Teacher app.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| ATT-001 | Settings | Attendance mode (daily / period), edit window | Planned | P1 | CFG-005 | settings | page | — | Not Implemented |
| ATT-002 | Daily | Section sheet per date, bulk mark, teacher-scoped, idempotent submit | Planned | P0 | STD-004, ACD-012 | `/attendance/sheets` | grid | Unassigned teacher → 403 (AZ); resubmit doesn't duplicate (I) | Not Implemented |
| ATT-003 | Corrections | Corrections after the window, approval | Planned | P1 | ATT-002 | `/attendance/corrections` | page | — | Not Implemented |
| ATT-005 | Reports | Student / section monthly summary | Planned | P1 | ATT-002 | `/attendance/reports` | page | — | Not Implemented |
| ATT-004 | Period | Period attendance | Planned | P2 | TT-003 | `/attendance/periods` | grid | — | Not Implemented |
| ATT-006 | Alerts | Absence notification to guardians (push + in-app; no SMS for now) | Missing | P2 | SH-023, STD-013 | job | — | Only guardians with the notification flag (U) | Not Implemented |

### C.7 Timetable (TT)

**Tenant tables:** rooms, timetables, timetable_slots, substitutions, timetable_history.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| TT-001 | Rooms | Rooms CRUD | Planned | P2 | CFG-003 | `/rooms` | page | — | Not Implemented |
| TT-002 | Builder | Timetable + slots; teacher / room double-booking refused | Planned | P1 | ACD-010 | `/timetables` | grid editor | Conflict → 409 (E) | Not Implemented |
| TT-003 | View | Publish; view by section / teacher | Planned | P1 | TT-002 | `/timetables/:id/view` | view | — | Not Implemented |
| TT-004 | Substitutions | Substitutions | Planned | P2 | TT-003 | `/substitutions` | page | — | Not Implemented |

### C.8 Homework and assignments (HW)

**Tenant tables:** homework, homework_files, assignments, submissions, submission_files, grades.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| HW-001 | Homework | Create / list homework with files (teacher scope) | Planned | P1 | ACD-012, SH-030 | `/homework` | page | — | Not Implemented |
| HW-002 | Assignments | Assignments + submissions (recorded by staff / parent) | Planned | P2 | HW-001 | `/assignments` | pages | — | Not Implemented |
| HW-003 | Evaluation | Grade submissions + feedback | Planned | P2 | HW-002 | `/submissions/:id/grade` | page | — | Not Implemented |

### C.9 Examinations and results (EXM)

**Tenant tables:** grading_scales, grade_bands, exams, exam_classes, exam_papers, exam_schedules, exam_registrations,
marks, report_cards, published_results · **Security:** marks locked after submit; parents see only published results.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| EXM-001 | Grading | Grading scales and bands (seeded default) | Planned | P1 | CFG-005 | `/grading-scales` | page | Overlapping bands refused (I) | Not Implemented |
| EXM-002 | Exams | Exams, classes, papers (max marks) | Planned | P1 | ACD-006 | `/exams` | pages | — | Not Implemented |
| EXM-003 | Schedule | Exam schedule (rooms, invigilators) | Planned | P2 | EXM-002, TT-001 | `/exams/:id/schedule` | page | — | Not Implemented |
| EXM-004 | Registration | Exam registrations | Planned | P2 | EXM-002 | — | — | — | Not Implemented |
| EXM-005 | Marks | Marks entry per paper (teacher scope), submit / lock | Planned | P1 | EXM-002, ACD-012 | `/exams/:id/marks` | grid | Marks > max refused (V); locked → 409 | Not Implemented |
| EXM-006 | Results | Compute results and report cards | Planned | P1 | EXM-005, EXM-001 | `/exams/:id/results` | page | Totals equal generated columns (I) | Not Implemented |
| EXM-008 | Report card | Report card PDF | Planned | P1 | EXM-006, SH-041 | `/report-cards/:id/pdf` | button | — | Not Implemented |
| EXM-007 | Publish | Publish results (gate for parents) | Planned | P1 | EXM-006 | `/exams/:id/publish` | button | Unpublished invisible to parents (AZ) | Not Implemented |

### C.10 Fees (FEE)

**Tenant tables:** fee_heads, fee_structures, fee_items, student_fees, invoices, invoice_items, payments,
payment_allocations, discounts, invoice_adjustments, refunds, payment_reminders, receipt_templates (online_payments
unused) · **Security:** payments immutable (DB); refunds ≤ payment; `fees.collect` vs `fees.refund` separate;
receipts numbered.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| FEE-001 | Setup | Fee heads | Planned | P1 | CFG-005 | `/fee-heads` | page | — | Not Implemented |
| FEE-002 | Structure | Fee structures per class / session + items | Planned | P1 | FEE-001, ACD-006 | `/fee-structures` | page | — | Not Implemented |
| FEE-003 | Student fees | Assign to students; discounts / scholarships | Planned | P1 | FEE-002, STD-003 | `/student-fees`, `/discounts` | pages | — | Not Implemented |
| FEE-004 | Invoices | Monthly bulk invoice generation (job, idempotent per month) | Planned | P1 | FEE-003, ARC-018 | `/invoices/generate` | wizard | Re-run doesn't duplicate (I) | Not Implemented |
| FEE-005 | Collection | Counter payment + allocations + receipt PDF | Planned | P1 | FEE-004, SH-041 | `/payments` | collection screen | Over-allocation refused (DB) (I) | Not Implemented |
| FEE-009 | Reports | Dues list, daily collection, defaulters | Planned | P1 | FEE-005 | `/fees/reports` | pages | Totals reconcile (I) | Not Implemented |
| FEE-006 | Adjustments | Fines / waivers (invoice adjustments) | Planned | P2 | FEE-004 | `/invoices/:id/adjustments` | dialog | — | Not Implemented |
| FEE-007 | Refunds | Refunds | Planned | P2 | FEE-005 | `/refunds` | dialog | Refund > payment refused (DB) | Not Implemented |
| FEE-008 | Reminders | Due reminders to guardians (push + in-app + e-mail; no SMS for now) | Planned | P2 | SH-023, STD-013 | job | — | Only `can_view_fees` guardians (U) | Not Implemented |
| FEE-010 | Templates | Receipt templates | Planned | P3 | FEE-005 | — | — | — | Not Implemented |
| FEE-011 | Online | Online fee payment | Postponed | P3 | gateway decision | — | — | — | Not Implemented |

### C.11 Communication (COM)

**Tenant tables:** announcements, announcement_recipients, notifications, notification_templates,
notification_preferences, delivery_logs, conversations, conversation_members, messages, devices.

| ID | Submodule | Task | Existing | Pri | Depends | Backend / APIs | Frontend | Acceptance | Status |
|---|---|---|---|---|---|---|---|---|---|
| COM-001 | Templates | Notification templates + user preferences (seeded) | Planned | P1 | SH-023 | `/notification-templates` | page | — | Not Implemented |
| COM-002 | Announcements | Announcements with audience (all, branch, class, section, role) | Planned | P1 | COM-001, STD-013 | `/announcements` | page | Audience resolution correct (U) | Not Implemented |
| COM-003 | In-app | Notification inbox (list, mark read) | Planned | P1 | COM-001 | `/me/notifications` | bell | — | Not Implemented |
| COM-004 | Messaging | Teacher ↔ guardian conversations (only linked parties) | Planned | P2 | ACD-012, STD-013 | `/conversations` | page | Parent cannot message an unrelated teacher (AZ) | Not Implemented |
| COM-005 | Real-time | Socket.IO delivery for messages / notifications (tenant rooms) | Missing | P3 | COM-004 | gateway | — | Socket joins only its own tenant / user rooms (ISO) | Not Implemented |

### C.12 Secondary modules (build after their prerequisites; order to be set by you)

| ID | Module | Task | Existing | Pri | Depends | Tenant tables | Acceptance (short) | Status |
|---|---|---|---|---|---|---|---|---|
| ACC-001 | Accounting | Chart of accounts (seed + CRUD) | Planned | P2 | CFG-005 | accounts | Seed loads; codes unique | Not Implemented |
| ACC-002 | Accounting | Accounting periods (open / close) | Planned | P2 | ACC-001 | accounting_periods | Closed period refuses postings (DB) | Not Implemented |
| ACC-003 | Accounting | Auto journals from fee payments / refunds | Planned | P2 | ACC-002, FEE-005 | journal_entries, journal_lines | Balanced (DB) | Not Implemented |
| ACC-004 | Accounting | Expenses + categories | Planned | P2 | ACC-001 | expenses, expense_categories | Expense posts a journal | Not Implemented |
| ACC-005 | Accounting | Manual journals | Planned | P3 | ACC-002 | journal_entries | Unbalanced refused | Not Implemented |
| ACC-006 | Accounting | Trial balance, income statement | Planned | P3 | ACC-003 | transactions | Ties to journals | Not Implemented |
| PAY-001 | Payroll | Salaries and components | Planned | P2 | HR-001 | salaries, salary_components, salary_items | No overlapping periods (DB) | Not Implemented |
| PAY-002 | Payroll | Payroll run → payslips | Planned | P2 | PAY-001 | payroll_runs, payslips, payslip_adjustments | Net = generated column | Not Implemented |
| PAY-003 | Payroll | Payslip PDF | Planned | P2 | PAY-002, SH-041 | payslip_files | `payroll.view` only | Not Implemented |
| PAY-004 | Payroll | Salary payments (+ journal) | Planned | P3 | PAY-002, ACC-002 | salary_payments | Immutable | Not Implemented |
| LIB-001 | Library | Categories, books, copies | Planned | P3 | CFG-003 | book_categories, books, book_copies | — | Not Implemented |
| LIB-002 | Library | Loans, returns, fines | Planned | P3 | LIB-001, STD-001 | book_loans, book_returns | Copy not loanable twice | Not Implemented |
| TRN-001 | Transport | Vehicles, drivers, maintenance | Planned | P3 | HR-001 | vehicles, drivers, vehicle_maintenance | — | Not Implemented |
| TRN-002 | Transport | Routes and stops | Planned | P3 | TRN-001 | routes, route_stops | — | Not Implemented |
| TRN-003 | Transport | Student transport assignment (+ fee head) | Planned | P3 | TRN-002, FEE-003 | student_transport | — | Not Implemented |
| TRN-004 | Transport | GPS tracking | Planned | P3 | TRN-002 | gps_logs | Partitioning plan before volume | Not Implemented |
| INV-001 | Inventory | Item categories, items, stores | Planned | P3 | CFG-003 | item_categories, items, stores | — | Not Implemented |
| INV-002 | Inventory | Suppliers, purchase orders | Planned | P3 | INV-001 | suppliers, purchase_orders, purchase_order_items | PO total by trigger | Not Implemented |
| INV-003 | Inventory | Stock movements, levels | Planned | P3 | INV-002 | stock_movements, stock_levels | Append-only | Not Implemented |
| INV-004 | Inventory | Assets and assignment | Planned | P3 | INV-001, HR-001 | assets, asset_assignments | — | Not Implemented |
| CRT-001 | Certificates | Propose tables for templates + issued certificates (D9), needs your approval | Missing | P2 | D9 | proposed | Approved design | Not Implemented |
| CRT-002 | Certificates | Issue certificates (PDF, serial, verification code) | Missing | P2 | CRT-001, SH-041 | proposed | Public verify shows only validity | Not Implemented |
| RPT-001 | Reports | School dashboard KPIs (students, attendance today, dues) | Missing | P1 | ATT-005, FEE-009 | views | Numbers reconcile | Not Implemented |
| RPT-002 | Reports | Standard report catalogue + export | Missing | P2 | SH-040 | various | Sensitive columns masked | Not Implemented |
| AUD-001 | Audit | Tenant audit log viewer | Planned | P2 | SH-010 | audit_logs | `audit.view` only | Not Implemented |
| AUD-002 | Privacy | Consents + retention jobs (Q4 values to decide) | Planned | P3 | ARC-018 | consents, retention_rules | Old rows purged per rule | Not Implemented |
| AUD-003 | Privacy | Full school data export on request | Missing | P3 | SH-040 | all | Complete, encrypted | Not Implemented |

---

## Part D: Phase 3: Teacher app (Expo)

**Prerequisites:** ARC-004 (`/api/v1`), SH-022 (push), USR-001 (tenant auth), ACD-012 (teacher scope), plus each
feature's SMS module. **Reuse:** the app calls the same `/v1/school/...` endpoints as the web app (no teacher-only
copies of business logic). The only teacher-specific endpoints are aggregations like `/v1/teacher/dashboard`. Zod
schemas come from `packages/shared`. **Security:** bearer token in SecureStore, short access token + refresh
(`login_sessions`), device registration, no sensitive student fields, logout revokes the session. **Tests:** U + E for
any new endpoint, plus component tests, plus a B smoke test on an emulator for each feature.

| ID | Feature | Task | Pri | Depends (SMS / shared) | APIs | Acceptance | Status |
|---|---|---|---|---|---|---|---|
| TCH-001 | Foundation | Teacher app `apps/teacher` (Expo, D2): school address entry → tenant host, API client, error/loading states, i18n-ready. Generic pieces are written so ARC-032 can move them to `packages/mobile-core` | P1 | ARC-004, ARC-030 | — | Builds for Android / iOS | Not Implemented |
| TCH-002 | Auth | Sign-in (token `app = teacher`; users without a teacher role refused), refresh, SecureStore, device + push token registration (`devices.app_type = teacher`), sign-out | P1 | USR-001, SH-022 | `/v1/auth/school/*`, `/v1/me/devices` | Revoked session → sign-in screen | Not Implemented |
| TCH-003 | Dashboard | Today: classes, attendance pending, homework due | P1 | TT-003, ATT-002 | `/v1/teacher/dashboard` | Only own data | Not Implemented |
| TCH-004 | Profile | Teacher profile (read, change password) | P2 | HR-002, USR-008 | `/v1/school/me` | — | Not Implemented |
| TCH-005 | Classes | Assigned classes, sections, subjects | P1 | ACD-012 | `/v1/school/teacher-subjects?mine` | — | Not Implemented |
| TCH-006 | Timetable | My timetable | P1 | TT-003 | `/v1/school/timetables/mine` | — | Not Implemented |
| TCH-007 | Students | Student lists and basic profiles (no B-Form / medical) | P1 | STD-004 | `/v1/school/students` | Sensitive fields absent | Not Implemented |
| TCH-008 | Attendance | Mark attendance, offline queue (Expo SQLite), sync with idempotency key | P1 | ATT-002 | `/v1/school/attendance/sheets` | Offline marks sync once | Not Implemented |
| TCH-009 | Homework | Create homework with files | P2 | HW-001 | `/v1/school/homework` | — | Not Implemented |
| TCH-010 | Evaluation | Review and grade submissions | P2 | HW-003 | `/v1/school/submissions` | — | Not Implemented |
| TCH-011 | Exams | Exam schedule | P2 | EXM-003 | `/v1/school/exams` | — | Not Implemented |
| TCH-012 | Marks | Marks entry + submit | P1 | EXM-005 | `/v1/school/exams/:id/marks` | Locked after submit | Not Implemented |
| TCH-013 | Performance | Class / student results | P2 | EXM-006 | `/v1/school/exams/:id/results` | Only own sections | Not Implemented |
| TCH-014 | Materials | Learning materials (D10) | P3 | SH-030, D10 | `/v1/school/materials` | — | Not Implemented |
| TCH-015 | Announcements | Read announcements; class teacher posts to their section | P2 | COM-002 | `/v1/school/announcements` | — | Not Implemented |
| TCH-016 | Messaging | Conversations with guardians | P2 | COM-004 | `/v1/school/conversations` | — | Not Implemented |
| TCH-017 | Notifications | Push + inbox | P1 | COM-003, SH-022 | `/v1/me/notifications` | — | Not Implemented |
| TCH-018 | Leave | Own leave application | P3 | HR-007 | `/v1/school/leaves` | — | Not Implemented |
| TCH-019 | Student leave | Class teacher approves student leave requests | P2 | PAR-020 | `/v1/school/leave-requests` | — | Not Implemented |

## Part E: Phase 4: Parent app (separate Expo app, D2)

**Prerequisites:** STD-013 (guardian scope) for every feature. **Rule:** every parent endpoint takes a `studentId`
and is checked by `AccessScopeService` (approved link + the per-link flag); an id that is not theirs → 404.
**Security:** e-mail + password sign-in (e-mail mandatory, D18), no SMS for now; the app admits only users with an approved guardian link; no access to other guardians' contact data, only published
results and parent-visible documents. **Tests:** E + AZ for every endpoint with (a) own child, (b) sibling without a
link, (c) other school's child (ISO), (d) link not approved, (e) flag off.

| ID | Feature | Task | Pri | Depends | APIs (`/v1/parent/...`) | Acceptance | Status |
|---|---|---|---|---|---|---|---|
| PAR-001 | Auth | Parent app: sign-in by e-mail + password (token `app = parent`), refuse users with no approved guardian link, device registration (`devices.app_type = parent`) | P1 | USR-008, ARC-032 | `/v1/auth/school/*` | Unlinked parent sees nothing | Not Implemented |
| PAR-002 | Multi-school | Several school sign-ins in the Parent app on one device (D3) | P2 | PAR-001, D3 | — | Data never mixed between schools | Not Implemented |
| PAR-003 | Children | My children (approved links) | P1 | STD-013 | `/children` | — | Not Implemented |
| PAR-004 | Profile | Child academic profile (class, section, teachers) | P1 | PAR-003 | `/children/:id` | — | Not Implemented |
| PAR-005 | Attendance | Attendance calendar | P1 | ATT-005 | `/children/:id/attendance` | — | Not Implemented |
| PAR-006 | Homework | Homework and assignments | P1 | HW-001 | `/children/:id/homework` | — | Not Implemented |
| PAR-007 | Feedback | Assignment feedback / grades | P2 | HW-003 | `/children/:id/submissions` | — | Not Implemented |
| PAR-008 | Exams | Exam schedule | P2 | EXM-003 | `/children/:id/exams` | — | Not Implemented |
| PAR-009 | Results | Results and report cards (published + `can_view_results`) | P1 | EXM-007, EXM-008 | `/children/:id/results` | Unpublished → not listed | Not Implemented |
| PAR-010 | Performance | Performance trend | P3 | PAR-009 | `/children/:id/performance` | — | Not Implemented |
| PAR-011 | Fees | Invoices (`can_view_fees`) | P1 | FEE-004 | `/children/:id/invoices` | Flag off → 403 | Not Implemented |
| PAR-012 | Fees | Payment history + receipts | P1 | FEE-005 | `/children/:id/payments` | — | Not Implemented |
| PAR-013 | Fees | Outstanding dues | P1 | FEE-009 | `/children/:id/dues` | — | Not Implemented |
| PAR-014 | Fees | Online payment | P3 | FEE-011 | — | Postponed | Not Implemented |
| PAR-015 | Timetable | Child timetable | P2 | TT-003 | `/children/:id/timetable` | — | Not Implemented |
| PAR-016 | Notices | Announcements for my children's audience | P1 | COM-002 | `/announcements` | — | Not Implemented |
| PAR-017 | Events | School events and holidays | P2 | ACD-007 | `/events` | — | Not Implemented |
| PAR-018 | Messaging | Message my child's teachers | P2 | COM-004 | `/conversations` | Only linked teachers | Not Implemented |
| PAR-019 | Push | Push notifications | P1 | SH-022, COM-003 | `/v1/me/notifications` | — | Not Implemented |
| PAR-020 | Leave | Leave application for a child | P2 | STD-013 | `/children/:id/leave-requests` | — | Not Implemented |
| PAR-021 | Documents | Certificates and documents (`visible_to_parent`) | P2 | STD-009, CRT-002 | `/children/:id/documents` | Signed URL, short expiry | Not Implemented |
| PAR-022 | Dashboard | Parent dashboard (per child summary) | P1 | PAR-005, PAR-011 | `/dashboard` | — | Not Implemented |

---

## Part F: cross-cutting checklists

### F.1 Shared components and reusability

| Item | Built once in | Used by | Task |
|---|---|---|---|
| Validation schemas, types, constants | `packages/shared` | API, web, admin, Teacher app, Parent app | ARC-030 |
| Mobile API client, sign-in, school address entry, push registration, UI kit | `packages/mobile-core` | Teacher app, Parent app | ARC-032 |
| UI primitives, data table, form field, states, `<Can>` | `packages/ui` | web, admin | ARC-031, SH-050 |
| Error shape + global filter | `common/errors` | all API modules | ARC-002 |
| Logger with request / tenant id | `common/logging` | all | ARC-003 |
| Tenant resolver / context / DB / guard | `tenancy/` | every school endpoint, jobs, both apps | ARC-014…018 |
| Permission catalogue + `PermissionGuard` + `@RequirePermission` | `identity/` + `platform/` | admin and school APIs | ARC-020, SA-011, USR-001 |
| `AccessScopeService` (branch / teacher / guardian) | `identity/` | all school modules, both apps | USR-001, ACD-012, STD-013 |
| Audit writers (master + tenant) | `common/audit`, `tenancy/` | all writes | SH-010 |
| Jobs + tenant job context | `jobs/`, `tenancy/` | provisioning, usage, invoices, reminders, backups | ARC-007, ARC-018 |
| E-mail / SMS / push / notification orchestrator | `shared-services/` | onboarding, auth, attendance, fees, COM | SH-020…023 |
| Files (SeaweedFS, signed URLs) | `shared-services/files` | logo, documents, homework, proofs, backups | SH-030 |
| PDF + exports | `shared-services/` | receipts, report cards, payslips, certificates, reports | SH-040, SH-041 |
| Pagination / list query | `common/pagination` | every list | SH-001 |
| Settings service | `school/settings` | all modules | CFG-005 |

Platform-level (master DB): SA, ONB, BIL, platform audit. Tenant-level (school schema): everything in Part C.
**Shared code never mixes the two clients.** A service gets either `PrismaService` (master) or `TenantDbService`
(school), never both, except provisioning, and the profile sync in CFG-001.

### F.2 Security and multi-tenancy checklist

| Area | Control | Task(s) |
|---|---|---|
| Tenant identification | `schools.id` everywhere; school address = verified domain | Existing |
| Tenant resolution | From trusted forwarded host only, via `school_lookup` (T1) | ARC-014 |
| Context lifecycle | AsyncLocalStorage per request / job; no global mutable tenant state | ARC-015, ARC-018 |
| Schema selection | `SET LOCAL` inside a transaction; names from `school_schemas` only (T4) | ARC-016 |
| Tenant-specific DB access | Per-school role privileges; `sms_app` has no rights of its own | ARC-012, ARC-016 |
| Cross-tenant prevention | Token `tid` = host tenant (T3); ISO test suite on every module | ARC-017, SEC-040 |
| Secure provisioning | Separate provisioning role; quoted identifiers; one transaction; audited | ONB-030 |
| Authentication | bcrypt 12 (existing), lockout (existing), server-side sessions, mandatory authenticator-app 2FA for Super Admin | SA-014, SA-015, USR-001 |
| Support impersonation | Permission + recent 2FA + reason; 30-minute session; banner; blocked sensitive actions; audited on both sides; visible to the school owner | SA-040…SA-045 |
| Dashboard-entered secrets | Encrypted at rest (AES-256-GCM, server-held key), write-only in UI | SA-051 |
| Authorization | Permission guard on every route; data scopes in services; deny by default | SA-011, USR-001, SEC-041 |
| API security | Versioned; validated input (Zod, existing); generic errors; no stack traces | ARC-002, ARC-004 |
| SQL injection | Prisma parameterised queries; raw SQL only in `TenantDbService` / provisioning with quoted identifiers; lint rule against `$queryRawUnsafe` elsewhere | ARC-016, SEC-012 |
| XSS | React escaping; no `dangerouslySetInnerHTML`; `custom_css` not rendered unsanitised; CSP | SEC-001, SEC-011 |
| CSRF | Origin check + required custom header on cookie-authenticated writes, because all school subdomains are the same site | SEC-002 |
| Rate limiting | Existing per route; move to Redis store when scaled | SEC-004 |
| Password security | Policy in shared Zod; reset via hashed OTP; sessions revoked on reset | SEC-005, USR-008 |
| Token / session security | httpOnly, host-only, Secure in prod; `sid` revocable; short mobile access tokens + refresh | SA-014, SEC-010, TCH-002 |
| File upload security | MIME sniffing, size limits, tenant prefix, signed URLs, AV scan | SH-030, SH-031 |
| Audit logging | Master and tenant append-only; reads of sensitive data audited | SH-010, STD-001 |
| Sensitive data | B-Form, medical, CNIC, salary behind separate sensitive permissions; masked in exports; never in logs | STD-001, HR-001, SH-040, ARC-003 |
| Secrets | No secrets in repo / DB; env validated; prod secrets store (D8) | ARC-001, SEC-006 |
| Backup / DR | Master PITR; per-school dumps; encrypted; restore drill | ONB-042, OPS-005, SEC-043 |
| Security testing | ISO + AZ suites in CI; dependency audit; pre-launch ASVS review | SEC-040, SEC-041, SEC-012, SEC-042 |

| ID | Task | Pri | Depends | Acceptance | Status |
|---|---|---|---|---|---|
| SEC-001 | Security headers on API (helmet) + CSP / HSTS / frame-ancestors on Next apps | P1 | — | Headers present (E) | Not Implemented |
| SEC-002 | CSRF: reject cookie-authenticated non-GET requests whose `Origin` is not the request host; require `X-Requested-With` | P1 | — | Cross-origin POST from another school subdomain → 403 (E) | Not Implemented |
| SEC-004 | Rate limiter storage on Redis | P2 | ARC-007 | Limits shared by 2 instances (I) | Not Implemented |
| SEC-005 | Password policy (length ≥ 10, not equal to e-mail/phone) in `packages/shared` | P1 | ARC-030 | V | Not Implemented |
| SEC-006 | Secrets handling doc + prod secret store (D8) | P1 | D8 | No secret in repo (scan) | Not Implemented |
| SEC-010 | Test that cookies are host-only, Secure in prod, never `Domain=.modernsms.org` | P1 | — | E | Not Implemented |
| SEC-011 | `branding.custom_css`: not rendered in v1 (or sanitised) | P1 | CFG-002 | — | Not Implemented |
| SEC-012 | CI: `pnpm audit`, secret scanning, lint rule forbidding unsafe raw SQL outside tenancy | P1 | QA-001 | CI fails on a high vulnerability | Not Implemented |
| SEC-040 | Tenant isolation suite (cross-host token, cross-tenant ids, DB role, jobs, files, cache, concurrency) | P0 | ARC-017, QA-005 | Runs in CI for every module | Not Implemented |
| SEC-041 | Authorization matrix test: every route declares a permission; each is tested without it | P1 | USR-001, SA-011 | A route without `@RequirePermission` fails a test | Not Implemented |
| SEC-042 | Pre-launch review against an OWASP ASVS L2 subset | P2 | Stage 9 | Findings fixed or accepted | Not Implemented |
| SEC-043 | Encrypted backups + restore drill | P1 | ONB-042 | Drill documented | Not Implemented |

### F.3 Testing and quality assurance checklist

| Level | Tooling | Rule |
|---|---|---|
| Unit | Vitest | Business rules, mappers, guards, scope logic; no DB |
| Integration / DB | Vitest + real PostgreSQL (test DB, 2 provisioned schemas) | Triggers, constraints, transactions, `TenantDbService` |
| API / e2e | Vitest + Supertest (existing) | Every endpoint: happy path + V + AZ + ISO |
| Tenant isolation | SEC-040 suite | Mandatory for every tenant endpoint |
| Frontend | Vitest + Testing Library (QA-003) | Components with logic; forms |
| Browser E2E | Playwright (QA-004) | Register → approve → sign in; key school flows; one smoke per mobile feature (Expo) |
| Performance | k6 or autocannon (QA-030) | 400-schema DB: provisioning time, p95 latency, catalog size |
| Regression | CI on every change | The whole suite must pass before "Completed – Awaiting Approval" |

| ID | Task | Pri | Depends | Status |
|---|---|---|---|---|
| QA-003 | Frontend test setup (web, admin) | P2 | ARC-031 | Not Implemented |
| QA-004 | Playwright setup + onboarding flow test | P2 | ONB-038 | Not Implemented |
| QA-030 | Load test with 400 schemas in one shared DB | P2 | ONB-030 | Not Implemented |

**Definition of done for every task:** acceptance criteria met; listed tests written and green; lint + tsc clean;
docs / DBML / ERD updated if the DB changed; no secrets or PII in logs; you have been given testing steps;
status set to Completed – Awaiting Approval.

### F.4 Deployment and operations (OPS)

| ID | Task | Pri | Depends | Status |
|---|---|---|---|---|
| OPS-001 | Dockerfiles (api, web, admin) + production compose | P2 | ARC-001 | Not Implemented |
| OPS-002 | Traefik: wildcard DNS, DNS-challenge wildcard certificate, routing, forwarded host | P2 | OPS-001 | Not Implemented |
| OPS-003 | Staging environment + deploy pipeline from CI | P2 | QA-001, OPS-002 | Not Implemented |
| OPS-004 | Sentry + Prometheus / Grafana dashboards and alerts | P2 | ARC-003 | Not Implemented |
| OPS-005 | Master DB backups (PITR) + restore test | P1 | OPS-001 | Not Implemented |

---

## Part G: next steps

1. D25 and D26 approved (2026-12-19). They are built in SA-051 and ARC-019.
2. Create the new repository and send me its URL, then authorise **QA-000**.
3. **ARC-010**: the tenant data-access spike. It is the biggest technical risk, and every Phase 2 task depends on its
   result.

Nothing else should start until you authorise a specific task ID.
