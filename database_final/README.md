# ModernSMS — final database blueprint

Multi-tenant School Management System on **PostgreSQL 15+**, **schema-per-school**:
one **master** database for the platform, and one **schema** per school (`school_<code>`) inside shared databases,
each created from the same tenant template.

```
database_final/
├── master/
│   ├── master_schema.sql          30 tables, 6 views  — executable DDL (authoritative)
│   ├── master_schema.dbml         generated from the executed schema (dbdiagram.io)
│   ├── master_documentation.md    per-table documentation (generated)
│   └── master_erd.md              ER diagrams (Mermaid): module overview, full diagram, one per module
├── tenant/
│   ├── tenant_schema.sql          145 tables, 10 views — template, run once per school inside its own schema
│   ├── tenant_schema.dbml         generated from the executed schema (dbdiagram.io)
│   ├── tenant_documentation.md    per-table documentation (generated)
│   └── tenant_erd.md              ER diagrams (Mermaid): module overview + one diagram per module (21)
├── reports/
│   ├── security_review.md         tenant isolation, roles & grants, secrets, sensitive data, audit
│   └── migration_plan.md          spec → final change log, provisioning, schema evolution, data migration, rollback
└── README.md
```

## Architecture in one page

```
            request: https://brightfuture.sms.com/...
                              │
                 ┌────────────▼──────────────┐
                 │ MASTER DB                 │  school_lookup:
                 │ schools, school_domains,  │  domain → tenant_id, status, host/port/database,
                 │ shared_databases,         │  schema_name, db_role, credentials_secret_ref
                 │ school_schemas, plans …   │
                 └────────────┬──────────────┘
                              │ app connects as the school's own role (password from the
                              │ secrets manager) and runs SET search_path = school_<code>
        ┌─────────────────────┴──────────────────────┐
┌───────▼─────────────────────────┐   ┌──────────────▼──────────┐
│ sms_shared_01 (up to ~400)      │   │ sms_shared_02 …         │
│  schema school_bf001  sms_bf001 │   │  schema school_xx0NN    │
│  schema school_ab002  sms_ab002 │   │  …                      │
│  same tables, no school_id      │   │                         │
└─────────────────────────────────┘   └─────────────────────────┘
```

**Tenant identifiers and schema mapping.** `schools.id` (UUID) is the tenant identifier everywhere in the platform.
`school_domains` maps host names to it (one primary domain, enforced). `school_schemas` (1:1, `UNIQUE tenant_id`)
says which shared database holds the school (`shared_databases`), the schema name, the school's login role and a
secrets-manager reference for that role's password. `tenant_code` is copied once into the school's
`school.school_code`. No foreign key crosses into a school schema; the only bridge is the `school_schemas` row
written by the provisioning job.

**Isolation between schools in one database.** Each school has its own schema, owned by a no-login owner role, and its own login role for
the app, which can use only that schema; `PUBLIC` has no access to any school schema, so one school's role gets "permission denied" on another
school's tables (tested). Every function in a school schema is pinned to that schema (`SET search_path`), so a
trigger can never touch another school's tables, and `tenant_schema.sql` refuses to install into `public`.

**Creating a new school (provisioning job, one transaction):**
```sql
CREATE ROLE sms_bf001_owner NOLOGIN;                      -- owns the tables (migrations only)
CREATE ROLE sms_bf001 LOGIN PASSWORD '<random, stored in the secrets manager>';   -- used by the app
GRANT CONNECT ON DATABASE sms_shared_01 TO sms_bf001;
CREATE SCHEMA school_bf001 AUTHORIZATION sms_bf001_owner;
REVOKE ALL ON SCHEMA school_bf001 FROM PUBLIC;
SET LOCAL ROLE sms_bf001_owner;
SET LOCAL search_path = school_bf001;
-- contents of tenant/tenant_schema.sql
RESET ROLE;
GRANT USAGE ON SCHEMA school_bf001 TO sms_bf001;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA school_bf001 TO sms_bf001;
ALTER ROLE sms_bf001 SET search_path = school_bf001;
-- plus the append-only REVOKEs listed in reports/security_review.md section 2
```
The job picks the active shared database with the most free slots (`database_capacity`), then records the result in
`school_schemas`. Full steps: `reports/migration_plan.md` §3.

**Authentication across the boundary.**

| Who | Identity stored in | Login flow |
|---|---|---|
| Platform staff (Super Admin, Support, Billing) | master `admins` | Log in on the platform admin host; RBAC from `admin_user_roles` → `admin_role_permissions`. Sessions in `admin_sessions`. |
| School staff, teachers, parents | tenant `users` | Host name → master `school_lookup` → school schema → verify credentials in that schema → RBAC from tenant `user_roles` / `role_permissions` / `user_permissions` (+ branch scope, guardian / teacher-assignment scope). Session stored in the school's `login_sessions`, and the session/JWT carries `tenant_id`, which must match the host on every request. |
| Platform staff acting inside a school (support) | master, audited | Break-glass: time-limited credential + `audit_logs` entry; never a school `users` row by default. |

Mobile apps are white-labelled per school (`app_settings`), so they know their tenant host; a parent with
children in two schools has an account in each school (see open question Q1 below).

## Key design decisions

1. **Schema per school, no `school_id` in tenant tables** — each school has its own schema and login role; all UNIQUE
   constraints are naturally per school; functions are pinned to their schema.
2. **Cycles removed** in master: `schools.database_id` and `schools.subscription_id` dropped (replaced by the 1:1
   `school_schemas.tenant_id` and the `current_subscriptions` view + "one live subscription" partial index).
3. **Composite foreign keys** guard every intentional denormalisation (class/section/branch, student/enrollment,
   attendance date, teacher assignment/class-subject, route/stops, invoice tenant).
4. **Derived values are generated columns** (full name, invoice totals/balances, obtained marks, net salary, leave
   remaining) or trigger-maintained (invoice subtotal & paid amount, PO total) — no drifting copies.
5. **Financial rules live in the database**: immutable confirmed payments, allocation/refund limits, balanced &
   immutable posted journals, closed periods.
6. **Duplicates merged with compatibility views** (`tenant_audit_logs`, `employee_salary_history`,
   `attendance_settings`, `parent_app_settings`, `teacher_app_settings`, `student_documents_access`).
7. **VARCHAR + CHECK instead of ENUM types** — transactional migrations across many school schemas, ERD-friendly.
8. **No secrets in either database** — only `*_secret_ref` pointers to a secrets manager; tokens stored as hashes.
9. **Append-only audit** tables enforced by trigger (and by revoked privileges, see security review).
10. **Manual subscription billing for now** — no payment gateway. A subscription starts `pending`; staff record the
    offline payment (with proof), a platform user verifies it, then activates the subscription. The database refuses a
    live paid subscription without `activated_by/at` and a succeeded payment without `verified_by/at`. Worklist view:
    `pending_activations`. Steps in `reports/migration_plan.md` §3a; gateway columns are kept for later.

11. **Short everyday table names** - e.g. `schools`, `admins`, `plans`, `invoices`, `attendance`, `marks`,
    `payslips`, `routes`.

12. **Two subscription pricing models** - `flat` (fixed monthly or yearly price) or `per_user` (monthly price per
    student + per teacher, e.g. PKR 50 and PKR 100, with an optional minimum monthly fee). Agreed prices are copied
    onto each subscription, so changing a plan's price never changes what existing schools pay. Each school's
    `billable_counts` view is read daily into `school_usage`; `billing_preview` shows this month's expected charge;
    invoices itemise students and teachers in `invoice_lines`. Details: `reports/migration_plan.md` §3b.

13. **School onboarding and approval** - a school registers itself: a `schools` row (status `pending`, School ID
    `tenant_code` = SCH00001, SCH00002 … from `school_code_seq`) and its administrator login in `school_accounts`
    (master, because the school must sign in before it is approved and before its schema exists). A Super Admin
    approves (pending → active), rejects (pending → rejected, reason required), deactivates (active → inactive,
    reason required) or reactivates (inactive → active). `ck_schools_approved` makes an active school impossible
    without `approved_by/at`; every change is written to `audit_logs`. The API checks the status on every request:
    the school dashboard is refused (403 `SCHOOL_NOT_ACTIVE`) unless the school is active. Details:
    `reports/migration_plan.md` §3.

## Assumptions

1. PostgreSQL 15 or later (needed for `UNIQUE NULLS NOT DISTINCT`).
2. **Schema per school (confirmed):** one PostgreSQL schema per school inside shared databases of about 400 schools
   each; one login role and one owner role per school. A large school can get a database of its own (same tables).
3. School users authenticate against their school's schema after the host name is resolved through master. A person with
   children in two schools has two accounts.
4. Phone number is the mandatory login identifier for school users (spec: `phone` not nullable); e-mail optional.
5. A fee payment belongs to one student (spec has `payments.student_id`). Allocating it to a sibling's invoice is
   not blocked by the DB — decide in the application.
6. `book_returns.returned_by` is interpreted as the staff user who received the book.
7. `grade_level` range −3…16 (pre-school negative/zero, up to A-levels).
8. Day of week uses ISO numbering (1 = Monday).
9. Students do not have logins (no `user_id` on `students`); submissions on their behalf record `submitted_by`.
10. Currency is per school (`school.currency`); amounts are not multi-currency inside a school.
11. **No payment gateway for now** (confirmed): platform subscriptions are paid offline and activated manually by
    platform staff. Enforced: `pending` subscriptions are not live; live paid subscriptions need `activated_by/at`;
    succeeded payments need `recorded_by` (or a gateway reference) and `verified_by/at`. Gateway-related columns/tables
    are retained, unused, for a later phase.
12. **Pricing** (confirmed): plans are `flat` or `per_user` (per student + per teacher per month). Assumed:
    a billable student is `students.status = 'active'` and not deleted; a billable teacher is an employee with a
    teacher profile who is `active` or `on_leave`; the month is counted at its **peak** daily count by default
    (`count_method`, can be `period_end`); per-user plans are billed monthly.

## Open questions (defaults chosen; change if needed)

| # | Question | Default chosen |
|---|---|---|
| Q1 | Should one parent login see children across different schools (single parent app)? | No. Would need a global identity table in master + per-tenant mapping. |
| Q2 | Can a single receipt pay several siblings' invoices? | Not blocked; payment.student_id is the "payer" child. |
| Q3 | Re-enrollment within a session (re-admission after withdrawal)? | Allowed only if the earlier enrollment is `transferred_out` or `cancelled`. |
| Q4 | Retention periods (attendance, GPS, notifications)? | Table `retention_rules` exists; values to be decided. |

## Running the schemas

```powershell
docker run -d --name sms-pg -e POSTGRES_PASSWORD=devonly -p 55432:5432 postgres:16-alpine
```
```powershell
docker exec sms-pg psql -U postgres -c "CREATE DATABASE sms_master" -c "CREATE DATABASE sms_shared_01"
```
```powershell
docker cp master\master_schema.sql sms-pg:/tmp/master.sql; docker cp tenant\tenant_schema.sql sms-pg:/tmp/tenant.sql
```
```powershell
docker exec sms-pg psql -U postgres -d sms_master -v ON_ERROR_STOP=1 -q -f /tmp/master.sql
```
```powershell
docker exec sms-pg psql -U postgres -d sms_shared_01 -v ON_ERROR_STOP=1 -q -1 -c "CREATE SCHEMA school_demo; SET search_path = school_demo;" -f /tmp/tenant.sql
```

Repeat the last command with another schema name for each extra school. The application must run
`SET search_path = school_<code>` on each connection and `SET LOCAL app.current_user_id = '<users.id>'` in each transaction so that triggers can
record who changed what.

## ER diagrams

* **`master/master_erd.md` and `tenant/tenant_erd.md`** are the documentation diagrams. They are plain-text
  **Mermaid** blocks, so they are edited like code and reviewed in Git. They render on GitHub/GitLab, in VS Code's
  Markdown preview (with Mermaid support) and at <https://mermaid.live>, which can also export PNG/SVG.
  Each file starts with a legend (keys, line symbols) and a short "how to edit" note.
* The tenant schema is split into one diagram per module plus a module overview, because 145 tables do not fit one
  readable picture. Who-did-it columns (`created_by`, `approved_by` …, 70 FKs to `users`) are marked on the columns
  instead of drawn as lines.
* When the schema changes: edit the `.sql` file first, then the matching entity and lines in the `*_erd.md` file and
  the `.dbml` file.

## ERD import

* **dbdiagram.io**: create a diagram and paste the contents of `master/master_schema.dbml` or `tenant/tenant_schema.dbml`.
  Tables are grouped by module (TableGroups); CHECK constraints and triggers appear in each table's note.
  The two diagrams are separate on purpose — there are no cross-database relationships to draw.
* **Tools that read a live database** (DBeaver, DataGrip, pgAdmin ERD, SchemaSpy): run the SQL into an empty
  database and point the tool at it — every relationship is a real foreign key.
* **Tools that import SQL text**: each SQL file is split into PART 1 (tables, keys, constraints, indexes, comments —
  plain DDL) and PART 2 (PL/pgSQL functions, triggers, views). If an importer rejects `$$` function bodies, import
  PART 1 only; it contains every table and relationship.

## Keeping DBML and docs in sync

The DBML, `*_documentation.md` and `*_erd.md` were generated from the **executed** schema. If you edit a
`.sql` file, update the matching `.dbml`, documentation and ER diagram by hand (or regenerate them from the PostgreSQL catalog) so
they keep describing exactly the same schema.

## Validation status

Executed on clean `postgres:15` and `postgres:16-alpine` databases: both schemas load with `ON_ERROR_STOP`;
the tenant script loads into two school schemas in one database and refuses to load into `public`;
20/20 master, 12/12 per-user billing and 35/35 tenant behaviour tests (in each school schema) pass on both versions;
one school's login role is denied access to the other school's schema, and all 21 tenant functions are pinned
to their schema; DBML cross-checked against the catalog
(every table and every FK present); all 28 Mermaid ER diagrams render without errors (Mermaid 11) and
show every table and every FK (as a line, or on the column for who-did-it columns). Not yet done: parsing the DBML with the official `@dbml/core` parser /
importing into dbdiagram.io, and load/performance testing.

Onboarding step (schools onboarding columns + `school_accounts`): master loads on `postgres:16-alpine` (30 tables,
39 FKs); `ck_schools_approved`, the lowercase-email CHECK and one-account-per-school were checked to reject bad rows;
the API and web flow (register → pending → approve → deactivate → activate, reject) were run end to end. Re-run on
`postgres:15` and the tenant tests were not repeated for this step (tenant schema unchanged).
