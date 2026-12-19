# ModernSMS: audit of the existing project and architecture review

Audit date: 2026-12-19. Scope: everything in this repository: `apps/api`, `apps/web`, `apps/admin`, `database_final/`
(master + tenant SQL, DBML, ERDs, documentation, `reports/`), `docker-compose.yml`, and the dev database `sms_master`.

How to read this file: sections 1–8 and 10 are findings and recommendations. The executable plan (task IDs, order,
status) is in [`02-master-checklist.md`](02-master-checklist.md), the single source of truth for progress.

**Evidence rule used.** A feature is marked done only if its code path was read and it is covered by a passing test or
was run in the browser. A table, endpoint or file that exists is not, on its own, enough to call a feature done.

---

## 1. Existing project audit report (summary)

### 1.1 What exists

| Area | What is there | Size |
|---|---|---|
| `apps/api` | NestJS 12 (ESM), Prisma 7 (adapter-pg) on the **master DB only**, Zod DTOs + global pipe, Passport JWT (2 strategies), throttler, Swagger, audit service, e2e tests (Vitest + Supertest) | 3 feature modules (`auth`, `schools`, `health`) + `common`, `prisma` |
| `apps/web` | Next.js 16 school app: register, find-your-school, per-school sign-in at `<address>.modernsms.org`, status / welcome page | ~45 source files |
| `apps/admin` | Next.js 16 Super Admin app: sign-in, schools dashboard (summary cards, pending requests, table, detail, approve / reject / activate / deactivate) | ~40 source files |
| `database_final/master` | 30 tables, 6 views, triggers; executed and tested | `master_schema.sql` |
| `database_final/tenant` | 145 tables, 10 views, 21 functions; template for one schema per school; executed and tested in 2 schemas | `tenant_schema.sql` |
| `database_final/reports` | Security review (tenant isolation controls T1–T8, DB roles), migration / provisioning plan | 2 documents |
| Infra | `docker-compose.yml` with PostgreSQL 16 only | — |

### 1.2 Overall condition

* **Database design is the strongest part of the project.** It is far ahead of the code. Both schemas were
  executed and behaviour-tested. They cover all 21 tenant modules with composite foreign keys, financial
  integrity rules in the DB, append-only audit and no secrets.
* **Application code covers only the platform edge.** That is registration, onboarding approval, school addresses
  and the two sign-ins. It is clean and consistent with the architecture guidelines.
* **Nothing touches a school schema yet.** There are no rows in `shared_databases`, `school_schemas` or `setup_jobs`.
  No tenant database or schema exists, and there is no tenant data access layer, provisioning job, tenant user login
  or RBAC.

  That is the critical path: no Phase 2 module can start until a school's schema is provisioned and reachable
  safely.
* Stack items decided but not yet introduced: Redis, BullMQ, SeaweedFS, Socket.IO, Expo, Sentry/Prometheus,
  GitHub Actions, Traefik config, Zustand, Serwist/Dexie.

### 1.3 Functionality status

Legend: **Done** = fully implemented and working · **Improve** = works but needs improvement · **Partial** = partially
implemented · **Planned** = designed (DB / docs) but no code · **Missing** = neither · **Problem** = implemented but
architecturally problematic.

| # | Functionality | Status | Evidence / reason |
|---|---|---|---|
| 1 | Project structure (pnpm workspace, 3 apps, feature modules, services/hooks/components) | **Done** | Follows the agreed guidelines; lint + tsc clean. |
| 2 | Super Admin sign-in (password, lockout after 5 failures, attempt log in `admin_logins`, timing-safe) | **Improve** | Works and is tested. But sessions are stateless JWTs (8 h): `admin_sessions` is unused, sign-out only clears the cookie, a stolen token stays valid until expiry, and there is no 2FA (`admin_otp_codes` unused). |
| 3 | Super Admin authorization | **Problem** | Only checks "has role `super_admin`". `admin_permissions` / `admin_role_permissions` exist but have **0 rows** and no code reads them. Support/Billing staff roles from the design are impossible. |
| 4 | Platform admin user management (create staff, roles, disable) | **Missing** | Only the `seed:admin` script creates one Super Admin. |
| 5 | School registration (name, contact, letters-only address, live availability check, suggestions) | **Done** | e2e tested + browser checked. Gaps are listed separately: no e-mail verification, no anti-bot check. |
| 6 | School web address / subdomain routing | **Done** (dev) / **Planned** (prod) | Works on `*.localhost`. Wildcard DNS, certificate and Traefik are documented only. |
| 7 | School account sign-in (bound to the school's address, lockout) | **Improve** | Works. Same stateless-JWT issue as #2. No `school_logins` attempt log (admins have one). No password reset. |
| 8 | Onboarding status workflow (approve / reject / activate / deactivate, reasons, audit history) | **Done** | Conditional updates, `ck_schools_approved`, audit rows, backend guard (`ActiveSchoolGuard`), e2e tested. |
| 9 | Backend enforcement of school status | **Done** for master routes | `ActiveSchoolGuard` re-reads status per request. Must be extended to tenant routes and to `school_schemas.status = ready`. |
| 10 | Tenant provisioning (schema, roles, seed defaults) | **Planned** | Fully designed in `migration_plan.md` §3 and `security_review.md` §2. No code. Approval sets `active` directly, skipping `provisioning`. |
| 11 | Tenant resolution (host → school) | **Partial** | The web proxy resolves the subdomain and the API looks schools up by slug. But the API never sees the Host, and nothing uses the `school_lookup` view. Control T1 is not yet applied to API requests. |
| 12 | Tenant context (per-request school, schema, user) | **Missing** | No `TenantContext`, no tenant DB access, no `SET search_path` / `SET LOCAL app.current_user_id`. |
| 13 | Tenant users, roles, permissions (school staff / teachers / parents) | **Planned** | Tables exist (`users`, `roles`, `permissions`, `user_roles`, `user_permissions`, `user_branches`, `login_sessions`, `otp_codes`). No code, no seed catalogue. |
| 14 | School configuration (profile, branding, settings, branches) | **Planned** | Tables exist in the tenant schema. Only master `schools` columns are editable (at registration). |
| 15 | Subscriptions, plans, manual billing | **Planned** | Master tables, triggers and views exist (`plans`, `subscriptions`, `invoices`, `payments`, `pending_activations`, `billing_preview`). 0 rows, no code. |
| 16 | Platform audit logging | **Partial** | `AuditService` writes the append-only `audit_logs` for school status changes and registration. There is no audit for admin sign-in (beyond `admin_logins`) or settings, and no audit viewer. |
| 17 | Validation | **Done** | Zod DTOs + global pipe; one error shape `{ message, errors[] }`; tested. |
| 18 | Exception handling / API response standard | **Partial** | Nest default filter plus the Zod shape. There is no global exception filter, no request id, Prisma errors are mapped ad hoc (one place), and there is no success envelope convention (acceptable — see ARC-006). |
| 19 | Logging and monitoring | **Missing** | No structured logger, request logging, Sentry or metrics. |
| 20 | Security headers / CSRF | **Partial** | httpOnly + SameSite=Lax cookies and same-origin proxy. There are no security headers (helmet), no Origin check on state-changing requests, and every `*.modernsms.org` subdomain is the *same site* (see SEC-010). |
| 21 | Rate limiting | **Done** (single instance) | Global 120/min; login 10/min; register 5/min; directory 60/min. In-memory store, so limits are per process (needs Redis once scaled). |
| 22 | Configuration / secrets | **Improve** | `.env` + `.env.example` and `ConfigModule`. There is no env validation at start-up, and no secrets-manager integration (needed for tenant DB roles, T5). |
| 23 | API versioning | **Missing** | Routes are `/api/...`. Mobile apps cannot be force-updated, so `/api/v1` is needed before Phase 3. |
| 24 | Automated tests | **Partial** | API: 7 e2e tests (good quality). There are no unit tests, no frontend tests and no CI. |
| 25 | Reusable frontend code | **Improve** | The web and admin apps each carry their own copy of `components/ui`, `http-client`, `errors`, `format` and `use-debounced-value`. The address rule is duplicated between the API and web. |
| 26 | DB migrations (master) | **Partial** | A hand-applied `changes/2026-12-19_*.sql`, then `prisma db pull`. There is no applied-migrations record for master. |
| 27 | DB migrations (tenant, across schools) | **Planned** | Runner designed (`migration_plan.md` §4). Not built. |
| 28 | Backups / restore | **Planned** | `backups` table + design. No jobs. |
| 29 | School dashboard (school app) | **Partial** | Placeholder "Welcome" + status only. |

---

## 2. Existing architecture review

### 2.1 Decisions to keep (sound, already validated)

| Decision | Why keep it |
|---|---|
| Schema per school in shared databases (~400 / DB) + one master DB | Strong isolation by DB role (not by a `WHERE`). It was tested: one school's role is denied the other's tables. All UNIQUE constraints are naturally per school. A big school can move to its own DB. |
| Master never has FKs into school schemas; `school_schemas` is the only bridge | Correct for independent lifecycles. |
| Business integrity in the DB (generated columns, immutable payments, balanced journals) | Survives app bugs and direct SQL by support staff. |
| VARCHAR + CHECK instead of ENUM | Migrations across hundreds of schemas stay transactional. |
| No secrets in DB (`*_secret_ref`), hashed tokens | Matches the Master Prompt. |
| Separate admin app / school app, separate cookies and JWT audiences, host-only cookies | Tested: tokens are not interchangeable. |
| Letters-only school address = subdomain; school sign-in bound to its address | Simple, and it already enforces "an account works only on its own school's address". |
| NestJS feature modules, thin controllers, Zod DTOs, services; frontend services/hooks/components | Agreed guidelines, applied consistently. |
| Manual subscription billing, `flat` / `per_user` pricing | Confirmed business decision; DB enforces the activation trail. |

### 2.2 Weaknesses found

| # | Current situation | Problem | Recommendation | Impact | Priority |
|---|---|---|---|---|---|
| A1 | No tenant data access layer | Phase 2 cannot start. | Build one `TenantModule`: host → `school_lookup` → tenant context → tenant DB client (ARC-010…ARC-016). | New code only; no change to existing modules. | **P0** |
| A2 | Design says "one login role per school, password from secrets manager, per-tenant connection pool" (T4/T5) | 400 schools × a pool each = thousands of connections per API instance. It also adds a secrets-manager dependency on the hot path. | **Recommended change (needs your approval, ARC-011):** the app connects as one role `sms_app` that is *granted membership* of every school role (`GRANT sms_<code> TO sms_app`). Each tenant transaction starts with `SET LOCAL ROLE sms_<code>; SET LOCAL search_path = school_<code>, pg_temp; SET LOCAL app.current_user_id = …`. Isolation is still enforced by PostgreSQL privileges. `SET LOCAL` is reset at commit, so a pooled connection can never keep one school's context. This uses one shared pool per shared database. | Changes T4/T5 in `security_review.md` and README. `school_schemas.credentials_secret_ref` becomes optional (keep the column, unused). There is no table change. Trade-off: a compromised `sms_app` can switch to any school. That is the same blast radius as an app that holds every school's password, and it is simpler to rotate. | **P0** decision |
| A3 | Prisma 7 client is generated for master only | A second client is needed for the 145-table tenant schema. Prisma may qualify table names with a fixed schema, which would break one client serving many schemas. | **Spike first (ARC-010):** prove that one generated tenant client, inside `$transaction` with `SET LOCAL search_path`, reads the right school. If it cannot, use Prisma's `schema`-less generation or a thin query layer for tenant modules. **No claim is made here that it works; it must be tested.** | Decides the tenant repository pattern for all of Phase 2. | **P0** |
| A4 | Stateless JWT sessions; `admin_sessions` / `login_sessions` unused | No real sign-out, no "sign out other devices", no revocation when an account is disabled (only mitigated because the strategy re-reads the account). | Keep the JWT format but add `sid` (session id). Store the session row (hash) in `admin_sessions` / tenant `login_sessions`, check it is not revoked or expired in the strategy, and revoke it on sign-out. | Small change to `SessionService` + 2 strategies; existing tests extended. | P1 |
| A5 | Admin authorization is "is super_admin" | Support / billing staff are impossible, and permissions are 0 rows. | Seed the platform permission catalogue + `super_admin`, `support`, `billing` roles. Add a `@RequirePermission('schools.approve')` decorator + `AdminPermissionGuard`. Super Admin keeps all permissions. | Controller decorators added; no behaviour change for the Super Admin. | P1 |
| A6 | Two identities for the school administrator: master `school_accounts` (before approval) and tenant `users` (after provisioning) | Two passwords and two sign-ins would confuse users and duplicate logic. | **Recommended (needs approval, ONB-032):** at provisioning, create the tenant owner `users` row from `school_accounts` (same name, e-mail, phone, password hash), with role `school-owner`. Afterwards the school's sign-in on its address authenticates against the tenant `users`. `school_accounts` stays only for pending / rejected / inactive schools to see their status. | No table removed. The login service picks the store by `school_schemas.status`. | P0 |
| A7 | Approve sets `active` immediately | A school could be "active" with no schema. | Approve → `provisioning` (job queued) → `active` only after the job succeeds; on failure, stay `provisioning` with a visible retry. The `provisioning` status already exists in `ck_schools_status`. | `TRANSITIONS` + admin UI; e2e updated. | P0 |
| A8 | API does not see which host a request came from | T1/T3 cannot be enforced, and a bearer token could be replayed via another host later. | The Next proxies forward `X-Forwarded-Host` (and Traefik in prod). The API trusts it only from the proxy (`trust proxy`). A `TenantResolver` maps it to a school, and the guard rejects if the token's `tenant_id` ≠ resolved tenant. | New guard; tokens gain `tid`. | P0 |
| A9 | Shared UI / client code is copied between web and admin (later also Expo) | Drift, and every fix has to be made twice or three times. | Add `packages/shared` (Zod schemas, types, constants such as the address rule and error shape, shared by API and apps) and `packages/ui` (shadcn primitives, states, form field, data table) **when the second real consumer appears**, i.e. at the start of Phase 2 (ARC-030). | Moves files; no behaviour change. | P1 |
| A10 | No `/api/v1` prefix | Mobile clients pin to URLs. | Add URI versioning `v1` (Nest `enableVersioning`) before any mobile work; keep `/api/...` aliases for the web apps until they are switched. | Small. | P1 (before Phase 3) |
| A11 | No env validation, logging, error filter, request id | Failures are hard to diagnose in production. | Zod-validated config at boot; `nestjs-pino` (or Nest Logger JSON) with request id; one global exception filter (maps Prisma P2002/P2025, hides internals); Sentry. | Additive. | P1 |
| A12 | Master schema changes are hand-applied | Prod/dev drift risk. | Keep `database_final/master/master_schema.sql` as the source of truth, number the change files (`changes/V002__school_addresses.sql`) and record them in a small `schema_changes` table applied by a script in CI and deploy (ARC-040). | Adds one master table (needs approval) or uses `settings`. | P1 |
| A13 | Rate-limit store is in memory | Each API instance has its own counters. | Move to Redis storage when Redis is introduced (needed for BullMQ anyway). | Config only. | P2 |
| A14 | Background work not possible (no queue) | Provisioning, migrations, usage counting, reminders and notifications all need jobs. | Introduce Redis + BullMQ (tech stack). `setup_jobs` stays the durable record and audit of each infrastructure job; BullMQ only executes. | New infra service in compose. | P0 (with provisioning) |

### 2.3 Not recommended (over-engineering for now)

* Microservices, CQRS / event sourcing, GraphQL, a generic "repository base class" for 145 tables.
* PostgreSQL Row-Level Security inside a school schema. The security review already defers it, and app-level scoping
  (guardian / teacher-assignment) comes first.
* A payment gateway (confirmed: manual billing first; the columns are kept).
* Custom domains per school (`school_domains.domain_type = 'custom'` exists). Postpone until a school asks.
* Offline web (Serwist/Dexie). Postpone to after the Teacher app attendance, where offline matters most.

---

## 3. Master database analysis

30 tables, 6 views (`tenant_audit_logs`, `billing_preview`, `current_subscriptions`, `pending_activations`,
`school_lookup`, `database_capacity`), triggers for `updated_at`, append-only audit, payment protection, pricing
copy, invoice totals.

| Group | Tables | Responsibility | Used by code today |
|---|---|---|---|
| Platform identity & access | `admins`, `admin_roles`, `admin_permissions`, `admin_role_permissions`, `admin_user_roles`, `admin_sessions`, `admin_otp_codes`, `admin_logins` | Platform staff, RBAC, sessions, 2FA, sign-in log | `admins`, `admin_roles`, `admin_user_roles`, `admin_logins` only |
| Tenant registry | `schools`, `school_accounts`, `school_domains`, `shared_databases`, `school_schemas`, `setup_jobs`, `school_usage`, `backups` | Tenant identity, address, pre-approval login, where its data lives, infra jobs, usage, backups | `schools`, `school_accounts`, `school_domains` |
| Subscriptions & billing | `plans`, `plan_features`, `subscriptions`, `invoices`, `invoice_lines`, `payments` | Plans, per-school subscription, manual invoices and verified payments | none |
| Platform operations | `settings`, `notifications`, `announcements`, `tickets`, `ticket_messages`, `audit_logs`, `webhooks`, `integrations` | Platform config, admin notifications, announcements to schools, support tickets, audit, outgoing integrations | `audit_logs` |

**Relationships.** Clean, with no cycles (the earlier `schools.database_id` / `subscription_id` cycles were removed).
`school_schemas` is 1:1 with `schools` and N:1 with `shared_databases`. Who-did-it FKs go to `admins`.

**Findings:**

| # | Finding | Recommendation | Type |
|---|---|---|---|
| M1 | `schools.status` allows `provisioning`, `suspended`, `archived`, which the code does not use. `suspended_at` / `suspension_reason` duplicate `status_reason` / `status_changed_at` for the suspended case. | Use `provisioning` (A7). Keep `inactive` = deactivated by admin and `suspended` = non-payment (billing job). Document the difference; there is no table change. | Existing — use |
| M2 | `school_accounts.email` is globally unique | One person cannot register two schools with the same e-mail. Acceptable for now, but listed as open decision D7. | Existing — decision |
| M3 | No record of which master change files were applied | Add the change tracking (A12). | Proposed modification |
| M4 | `settings` (platform) has no defined keys | Define keys when the first feature needs them (registration open / closed, default trial days). | Existing — use |
| M5 | Missing: school-account sign-in attempts are not logged (admins have `admin_logins`) | After A6, tenant `users` sign-ins are logged in the tenant DB; a pre-approval account log is low value. **No new table proposed.** | — |
| M6 | Missing: e-mail verification for registration | Needs a token store for `school_accounts`. **Proposed new table `school_account_tokens`** (hash, purpose, expiry, attempts), or reuse the tenant pattern of `otp_codes`. Needs approval (ONB-011). | Proposed new table |

---

## 4. Tenant database analysis

145 tables, 10 views, 21 schema-pinned functions, in 21 modules (from `tenant_erd.md`). Every table has a UUID PK,
there is no `school_id`, composite FKs guard denormalised columns, and who-did-it columns go to `users`.

| Module (ERD) | Tables | Notes |
|---|---|---|
| Schema versioning | `migrations` | Mirrored into master `school_schemas.schema_version`. |
| Users | `users`, `files` | One identity table for staff, teachers and parents; phone is mandatory and unique; students do not sign in. `files` is the polymorphic file store. |
| School profile & settings | `school` (singleton), `branding`, `app_settings`, `settings`, `app_features`, `branches`, `departments` | Multi-branch built in. |
| Roles, permissions, access | `roles`, `permissions`, `role_permissions`, `user_roles`, `user_permissions`, `user_branches`, `devices`, `login_sessions`, `otp_codes` | Branch-scoped and time-limited roles; per-user allow/deny; device push tokens. |
| Employees | `employees`, `teachers`, `employee_documents`, `leave_types`, `leaves`, `staff_attendance`, `appraisals`, `emergency_contacts` | `teachers` is a 1:1 profile on `employees`. |
| Academics | `sessions` (academic years), `terms`, `classes`, `sections`, `subjects`, `class_subjects`, `teacher_subjects`, `calendar_events`, `holidays`, `syllabus`, `topics`, `lesson_plans` | `teacher_subjects` drives teacher scope. |
| Students & parents | `students`, `student_profiles`, `parents`, `guardians`, `admissions`, `enrollments`, `promotions`, `transfers`, `student_status_history`, `student_documents` | `guardians` carries per-link flags (`can_view_results`, `can_view_fees`, …), which drive parent scope. |
| Staff task delegation | `staff_tasks`, `delegated_actions` | Temporary scope + audited acting-for. |
| Attendance | `attendance_sheets`, `attendance`, `attendance_periods`, `period_attendance`, `attendance_corrections` | Daily and period attendance, corrections workflow. |
| Timetable | `rooms`, `timetables`, `timetable_slots`, `substitutions`, `timetable_history` | |
| Homework & assignments | `homework`, `homework_files`, `assignments`, `submissions`, `submission_files`, `grades` | |
| Examinations & results | `grading_scales`, `grade_bands`, `exams`, `exam_classes`, `exam_papers`, `exam_schedules`, `exam_registrations`, `marks`, `report_cards`, `published_results` | Publication gates parent visibility. |
| Fees | `fee_heads`, `fee_structures`, `fee_items`, `student_fees`, `invoices`, `invoice_items`, `payments`, `payment_allocations`, `discounts`, `invoice_adjustments`, `refunds`, `online_payments`, `payment_reminders`, `receipt_templates` | DB-enforced payment integrity. |
| Accounting | `accounts`, `accounting_periods`, `journal_entries`, `journal_lines`, `expense_categories`, `expenses`, `transactions` | Balanced, immutable posted journals. |
| HR & payroll | `salaries`, `salary_components`, `salary_items`, `payroll_runs`, `payslips`, `payslip_adjustments`, `salary_payments`, `leave_balances`, `payslip_files` | |
| Communication | `announcements`, `announcement_recipients`, `notifications`, `notification_templates`, `notification_preferences`, `delivery_logs`, `conversations`, `conversation_members`, `messages` | |
| Parent / teacher app support | `leave_requests`, `user_preferences` | Student leave requests by parents. |
| Library | `book_categories`, `books`, `book_copies`, `book_loans`, `book_returns` | |
| Transport | `vehicles`, `drivers`, `routes`, `route_stops`, `student_transport`, `vehicle_maintenance`, `gps_logs` | |
| Inventory & procurement | `item_categories`, `items`, `suppliers`, `purchase_orders`, `purchase_order_items`, `stores`, `stock_movements`, `assets`, `asset_assignments` | |
| Audit, integrations, privacy | `audit_logs`, `integrations`, `webhooks`, `exports`, `consents`, `retention_rules` | |

Views: `attendance_settings`, `parent_app_settings`, `teacher_app_settings`, `student_documents_access`,
`employee_salary_history` (compatibility views), `current_salaries`, `current_enrollments`, `student_list` (excludes
B-Form), `billable_counts`, `stock_levels`.

**Findings:**

| # | Finding | Recommendation | Type |
|---|---|---|---|
| T-1 | The design is complete enough for Phase 2. **No missing core module was found**, compared with the module list in your prompt. | Build on it; do not redesign. | — |
| T-2 | **Certificates** (leaving, character, bonafide) have no table. Only `student_documents` exists (uploaded files). | When the Certificates module is reached, propose `certificate_templates` + `issued_certificates` (serial no., verification code). Needs approval then. **Not proposed now (YAGNI).** | Proposed new tables (later) |
| T-3 | **Discipline** has no table. | Same: propose `discipline_incidents` only if you confirm the module is needed (open decision D9). | Proposed (later) |
| T-4 | **Hostel**: no tables, and nothing in your earlier spec asked for it. | Postpone; open decision D9. | — |
| T-5 | **Teacher leave**: `leaves` (employees) exists, and student leave is `leave_requests`. Both apps are covered. | — | Existing |
| T-6 | **Learning materials** for the Teacher app: no dedicated table. `lesson_plans`, `syllabus`/`topics` and `homework_files` exist. | Use `files` with `entity_type = 'learning_material'` + visibility, or propose `learning_materials` when the Teacher app reaches it (D10). | Decision later |
| T-7 | **Online fee payments**: `online_payments` exists and stays unused (no gateway). | Keep. | Existing |
| T-8 | `users.phone` is mandatory and unique, and is the login id for parents. The school owner registers with an e-mail. | At provisioning the owner gets a phone, which registration already asks for (`school_accounts.phone` is nullable → **make it required at registration**, ONB-021). | Proposed app change |
| T-9 | The permission catalogue is "seeded from code; identical keys in every tenant" but does not exist yet. | One versioned catalogue file in code (`permissions.catalog.ts`), synced into each tenant by the seed and migration runner (ARC-020). | Missing |
| T-10 | 145 tables × 400 schemas ≈ 58 000 tables per DB | Already noted in the design. Watch catalog size and `pg_dump` time during load tests (QA-030). | Risk |

---

## 5. Multi-schema architecture assessment

| Concern | Designed | Implemented | Assessment |
|---|---|---|---|
| Tenant identification | `schools.id` (UUID); `tenant_code` SCH00001; `slug` | Yes | Good. |
| Tenant resolution | Host → `school_lookup` (verified, active domain) | Web proxy only; the API looks up by slug from the body | **Gap (A8).** Must happen in the API from a trusted header. |
| Tenant context lifecycle | Per request: resolve → check status → bind session → set role/search_path → run → reset | None | **Gap (A1).** Use a request-scoped context (AsyncLocalStorage, not request-scoped providers, for performance). |
| Schema selection | `SET search_path = school_<code>` | None | Gap. Names come from `school_schemas` (CHECK-validated) and are quoted with `%I`. **Never from input.** |
| Connection management | Per-school role + password from secrets manager; pool reset with `DISCARD ALL` | None | **Change recommended (A2):** `SET LOCAL ROLE` inside a transaction on a shared pool per shared DB. |
| Cross-tenant access prevention | DB privileges + host binding + session binding | Partly: host-only cookies, sign-in bound to address | Finish T1, T3 and A2; add automated isolation tests (SEC-040…). |
| Provisioning | `setup_jobs`-driven, idempotent, one transaction | None | **Gap (P0).** |
| Migrations across tenants | Runner, waves, expand/contract | None | Needed before the first tenant schema change, so build it right after provisioning. |
| Background jobs per tenant | Explicit per-school context switch (T6) | None | The same tenant DB helper must be used by jobs. |
| Files per tenant | `schools/<tenant_id>/…` prefix, signed URLs (T7) | None | With SeaweedFS (S3 API). |
| Caches per tenant | Tenant id in every key (T8) | None | Rule for the shared cache service. |

**Verdict.** The multi-schema approach is sound and should be kept. Its database side is implemented and tested, and
its application side is not started. **Replacing it is not recommended.** The only recommended change is *how the app
connects* (A2). It keeps the isolation guarantee, and it removes the connection-count problem and the secrets
dependency on every request.

---

## 6. Existing authentication and onboarding assessment

**Works well (keep):**

* bcrypt cost 12 with timing-safe comparison;
* generic error messages and no account enumeration, including across school addresses;
* 5-failure / 15-minute lockout;
* stricter rate limits on sign-in and registration;
* httpOnly host-only cookies, separate audiences, and the strategy re-reading the account on every request;
* conditional status transitions with mandatory reasons, audit history shown in the admin app;
* letters-only addresses with a reserved list and DB CHECK.

**Gaps, in the order they matter:**

1. No provisioning, so "approved" schools have nothing to use (A7, ONB-030…).
2. School owner identity must move into the tenant after provisioning (A6).
3. Sessions are not revocable (A4).
4. Platform RBAC is not enforced beyond one role (A5).
5. No e-mail verification on registration and no anti-bot check, so spam registrations reach the approval queue
   (ONB-010/011).
6. No password reset for either app (needs the e-mail sending service, SH-020).
7. No 2FA for platform admins (`admin_otp_codes` exists). Recommended P1 for Super Admin, given their access to every
   school.
8. No Super Admin screen to edit a school (name, contact, address change), no school "configuration" step, and no
   subscription assignment.

---

## 7. Improved architecture recommendations (target shape)

```
apps/api/src
├── common/            validation, audit, errors (global filter), logging, config (validated env), pagination, crypto
├── platform/          (master DB) admins, admin RBAC, schools, onboarding, plans, subscriptions, billing, tickets, platform reports
├── tenancy/           TenantResolver (host→school), TenantContext (AsyncLocalStorage), TenantDb (SET LOCAL ROLE/search_path),
│                      provisioning jobs, tenant migration runner, permission catalogue sync
├── identity/          tenant users, sessions, OTP/password reset, school RBAC (PermissionGuard, scopes: branch/teacher/guardian)
├── school/            Phase 2 feature modules, one folder each (academics, students, attendance, fees …)
├── shared-services/   notifications (in-app/push/email; SMS postponed), files (SeaweedFS, signed URLs), exports, reports, jobs (BullMQ)
└── health/
packages/
├── shared/            Zod schemas + types + constants used by API, web, admin, mobile
├── ui/                shadcn primitives + data table + form field + states (web, admin)
└── mobile-core/       shared by both Expo apps: API client, sign-in/session storage, school address entry, push registration, UI kit
apps/teacher           Expo Teacher app (decision D2)
apps/parent            Expo Parent app (decision D2)
```

**Principles applied pragmatically:**

* **Repository pattern:** one data-access class per aggregate (e.g. `StudentsRepository`) only where queries are
  reused or complex. Simple CRUD stays in the service with the tenant client. There is no generic base repository.
* **DTOs:** Zod schemas live in `packages/shared`, so the API, web and mobile validate the same rules; the API keeps
  `createZodDto` wrappers.
* **Transactions:** every tenant operation already runs in a transaction (A2), so multi-table writes are atomic by
  default.
* **RBAC:** one `PermissionGuard` + `@RequirePermission()` for both stores, with separate catalogues (platform vs
  school). Data scopes (branch, teacher assignment, guardian link) are enforced in services through one
  `AccessScopeService`, never in controllers or the UI.
* **API:** `/api/v1`, nouns, cursor or page pagination (`?page&pageSize`, max 100), one error shape, OpenAPI
  generated from the Zod schemas.

---

## 8. Database-to-module mapping

| Roadmap module (ID prefix) | Master tables | Tenant tables |
|---|---|---|
| Platform admin & RBAC (SA) | admins, admin_roles, admin_permissions, admin_role_permissions, admin_user_roles, admin_sessions, admin_otp_codes, admin_logins | — |
| School onboarding (ONB) | schools, school_accounts, school_domains, audit_logs | users, roles, user_roles (owner created at provisioning) |
| Tenancy & provisioning (ARC) | shared_databases, school_schemas, setup_jobs, school_lookup, database_capacity | migrations, all seed tables |
| Subscriptions & billing (BIL) | plans, plan_features, subscriptions, invoices, invoice_lines, payments, school_usage, billing_preview, pending_activations, current_subscriptions | billable_counts (view) |
| Platform ops (SA) | settings, announcements, notifications, tickets, ticket_messages, integrations, webhooks, backups | — |
| School identity & RBAC (USR) | — | users, roles, permissions, role_permissions, user_roles, user_permissions, user_branches, login_sessions, otp_codes, devices |
| School configuration (CFG) | schools (mirror of name/timezone/currency) | school, branding, app_settings, settings, app_features, branches, departments, files |
| Academic structure (ACD) | — | sessions, terms, classes, sections, subjects, class_subjects, holidays, calendar_events |
| Staff & HR (HR) | — | employees, teachers, employee_documents, emergency_contacts, departments, leave_types, leaves, leave_balances, staff_attendance, appraisals |
| Teacher assignment (ACD) | — | teacher_subjects, sections.class_teacher_id, staff_tasks, delegated_actions |
| Students & admissions (STD) | — | students, student_profiles, admissions, enrollments, promotions, transfers, student_status_history, student_documents, current_enrollments, student_list |
| Parents & guardians (STD) | — | parents, guardians, users |
| Attendance (ATT) | — | attendance_sheets, attendance, attendance_periods, period_attendance, attendance_corrections, attendance_settings |
| Timetable (TT) | — | rooms, timetables, timetable_slots, substitutions, timetable_history |
| Curriculum (ACD) | — | syllabus, topics, lesson_plans |
| Homework (HW) | — | homework, homework_files, assignments, submissions, submission_files, grades |
| Exams & results (EXM) | — | grading_scales, grade_bands, exams, exam_classes, exam_papers, exam_schedules, exam_registrations, marks, report_cards, published_results |
| Fees (FEE) | — | fee_heads, fee_structures, fee_items, student_fees, invoices, invoice_items, payments, payment_allocations, discounts, invoice_adjustments, refunds, payment_reminders, receipt_templates, online_payments |
| Accounting (ACC) | — | accounts, accounting_periods, journal_entries, journal_lines, expense_categories, expenses, transactions |
| Payroll (PAY) | — | salaries, salary_components, salary_items, payroll_runs, payslips, payslip_adjustments, salary_payments, payslip_files, current_salaries |
| Communication (COM) | — | announcements, announcement_recipients, notifications, notification_templates, notification_preferences, delivery_logs, conversations, conversation_members, messages, devices |
| Parent/teacher support (PAR/TCH) | — | leave_requests, user_preferences, parent_app_settings, teacher_app_settings |
| Library (LIB) | — | book_categories, books, book_copies, book_loans, book_returns |
| Transport (TRN) | — | vehicles, drivers, routes, route_stops, student_transport, vehicle_maintenance, gps_logs |
| Inventory (INV) | — | item_categories, items, suppliers, purchase_orders, purchase_order_items, stores, stock_movements, assets, asset_assignments, stock_levels |
| Audit & privacy (AUD) | audit_logs, tenant_audit_logs | audit_logs, exports, consents, retention_rules, integrations, webhooks |
| Certificates (CRT) | — | student_documents, files + **proposed** tables (T-2) |

---

## 9. Decisions and open questions

Decisions taken by you on 2026-12-19 are marked **Decided**. Items marked **Needs approval** change the agreed
database design, so they wait for your explicit OK before any work.

| # | Topic | Decision | Affects |
|---|---|---|---|
| D1 | App DB connection model (A2) | **Decided:** one shared app role `sms_app` that switches into the school's own role for each transaction (`SET LOCAL ROLE` / `search_path`). Isolation stays enforced by PostgreSQL privileges. | ARC-011, ARC-012, ARC-016 |
| D2 | Mobile apps | **Decided:** two separate apps, a Teacher app and a Parent app. A teacher who is also a parent uses both with the same school account (one `users` row with both roles). Each app admits only its own role; the token carries an `app` claim (`teacher` / `parent`) checked by the API. Shared mobile code is in `packages/mobile-core`. | TCH-001, PAR-001, ARC-032 |
| D3 | Parent with children in two schools | **Decided (default):** one account per school; the Parent app can hold several school sign-ins on one device. | PAR-002 |
| D4 | School owner identity after provisioning (A6) | **Decided:** copy the owner into the school's tenant `users` at provisioning (same name, e-mail, phone, password hash; role `school-owner`). After that, the owner signs in against the tenant. `school_accounts` serves only schools that are not yet provisioned. | ONB-032, ONB-035 |
| D5 | Registration anti-spam | **Decided:** e-mail verification before a registration reaches the approval queue (CAPTCHA only if spam still appears). | ONB-010, ONB-011 |
| D6 | E-mail delivery; SMS | **Decided:** no SMS integration for now (in-app, push and e-mail only). The e-mail server (SMTP host, port, security, user, sender) is **configured by the Super Admin in the admin dashboard**, with a "send test e-mail" button. The SMTP password is write-only in the UI and stored encrypted (see D25). | SA-050, SA-051, SH-020 |
| D7 | One e-mail registering several schools | Default kept: not allowed. | — |
| D8 | Secrets on the VPS | Server secrets (`JWT_SECRET`, DB passwords, the secrets master key) live in Docker secrets / root-only env files on the VPS, never in git or the DB. Secrets entered in the dashboard use D25. | ARC-001, SEC-006 |
| D9 | Hostel, discipline, certificates | **Decided (default):** certificates in v1; discipline and hostel later. | CRT |
| D10 | Learning materials store | **Decided (default):** `files` with `entity_type = 'learning_material'`. | TCH-014 |
| D11 | Free trial | **Decided:** a free trial starts when the Super Admin approves a school (`subscriptions.status = 'trialing'`). Length is a platform setting, default 30 days. | BIL-002, SA-024 |
| D12 | Student login | **Decided (default):** none in v1. | — |
| D13 | Master change tracking (A12) | Default: tiny new master table `schema_changes`. **Needs approval** when ARC-040 starts. | ARC-040 |
| D14 | Other planning documents | You mentioned more plans and research. If they exist, please share them; this audit covers only the repository. | — |
| D15 | Source control | **Decided:** git, pushed to a new repository you create. You will give me the remote URL. CI assumes GitHub Actions; tell me if the repository is on another host. | QA-000, QA-001 |
| D16 | Production hosting | **Decided:** a VPS you will buy. Start with Docker + Traefik on one VPS; move the DB to its own server when schools grow. | OPS-001…005 |
| D17 | Launch scope | **Decided (default):** Phase 1 + configuration, academics, staff, students & parents, attendance, fees, exams & results, announcements, then the Teacher app. Library, transport, inventory, payroll and accounting come later. | Stage order |
| D18 | E-mail for every user | **Decided:** every user must have an e-mail address (staff, teachers, parents). E-mail is the sign-in id; invitations and password resets go by e-mail link. Phone stays as contact data. Requires D26. | USR-003, USR-004, USR-008, STD-012, PAR-001 |
| D19 | Two parents sharing one phone | Resolved by D18 + D26: sign-in is by e-mail, so parents may share a phone number. | STD-012 |
| D20 | Languages | **Decided (default):** English first, all text in translation files so Urdu can be added later. | All UI |
| D21 | Multi-branch schools | **Decided (default):** supported by the DB; branch controls appear only when a school has more than one branch. | CFG-003, USR-007 |
| D22 | Super Admin second sign-in step | **Decided:** authenticator app (TOTP), mandatory for Super Admins. | SA-015 |
| D23 | Mobile platforms | **Decided (default):** Android first, iOS after. | TCH-001, PAR-001 |
| D24 | Offline attendance in the Teacher app | **Decided (default):** needed. | TCH-008 |
| D25 | Storing secrets entered in the dashboard (SMTP password now; later gateways) | **Approved 2026-12-19: new master table `secrets`** (`ref`, `ciphertext`, `iv`, `auth_tag`, `key_version`, timestamps). Values are encrypted with AES-256-GCM by the API using a master key held only on the server (D8). `integrations.configuration_secret_ref` points to a row. The UI and API never return a stored value, and the key can be rotated (`key_version`). This is the "secrets manager" the design asks for, sized for one VPS; a hosted vault can replace it later behind the same `SecretsService`. | SA-050, SH-020 |
| D26 | Tenant `users`: e-mail mandatory | **Approved 2026-12-19: tenant schema change.** `users.email` becomes `NOT NULL` (unique per school, lower-case, already constrained). `users.phone` stays `NOT NULL` but its unique index `uq_users_phone` becomes a normal index, so parents can share a number. Applied to the template before any school is provisioned, so there is no data migration. DBML, documentation and ERD are updated in the same task. | ARC-019, USR-001 |
| D27 | Super Admin acting as a school user (impersonation) | **Decided (you asked for it); design below.** | SA-040…SA-045 |

### 9.1 Super Admin impersonation (D27)

This replaces the "read-only break-glass" in `security_review.md` §5, because you want support to be able to fix
problems, not only look.

* **Who can do it:** a platform admin with permission `schools.impersonate` (Super Admin by default) and a
  completed authenticator-app check (D22) within the last 15 minutes.
* **How it starts:**
  1. From the admin app, the Super Admin picks a school, then a user (school owner, admin, teacher or parent).
  2. They enter a mandatory reason.
  3. The API issues a short-lived session (30 minutes, no refresh) on that school's address. Its token contains
     `sub` = the school user, `tid` = the school, and `imp` = the admin id.
  4. A one-time link opens the school site already signed in.
* **What it shows:** a fixed banner: "Support session as <name>, started by ModernSMS support. End session."
* **What is blocked while impersonating:**
  * changing that user's password, e-mail or sign-in settings;
  * creating or removing school owners;
  * viewing or exporting B-Form and medical data, unless the admin also has a separate sensitive-data permission;
  * deleting the school's data in bulk.

  Everything else the impersonated user can do, the session can do.
* **Audit:**
  * master `audit_logs` records `tenant.impersonation.start` / `end` (admin, school, user, reason, IP);
  * each change made in the school writes a tenant `audit_logs` row whose metadata carries `impersonated_by` +
    the reason. The tenant actor stays the impersonated user, because tenant FKs point to tenant `users` only.
* **Transparency:** the school owner sees a "Support access" list (who, when, reason, duration) in the school
  dashboard.
* **Ending a session:** the admin can end it at any time, and it also ends when the admin signs out, is disabled,
  or the school is deactivated.
