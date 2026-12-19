# Security review

## 1. Tenant isolation model

**Isolation is by schema and role, not a `school_id` filter.** Each school has its own PostgreSQL schema
(`school_<code>`) inside a shared database, created from `tenant_schema.sql`, and its own PostgreSQL login role
(`sms_<code>`) that owns only that schema. `PUBLIC` has no rights on any school schema, so a school's role gets
"permission denied" on every other school's tables (tested). A forgotten filter in a query cannot leak another
school's rows, because those rows are in a schema the connection's role cannot read.

Two extra protections inside the database:
* Every function in a school schema is created with `SET search_path = school_<code>, pg_temp` (PART 3 of
  `tenant_schema.sql`), so triggers always work on their own school's tables, whatever the connection's search_path.
* `tenant_schema.sql` refuses to run in the `public` schema.

What schemas do **not** isolate, compared with separate databases: schools in one database share CPU, memory, disk,
connection limits and WAL, and a superuser or the provisioning role can see all of them. Keep the provisioning role
out of the application, and move a very large or demanding school to a database of its own (`max_schools = 1`).

That is necessary but **not sufficient**. The application must also guarantee that a request is attached to the right
school schema. Required application-level controls:

| # | Control | Why |
|---|---|---|
| T1 | **Resolve the tenant only from the verified host name** (`school_lookup`: `school_domains.is_active AND verification_status = 'verified'`), never from a header, query string or request body. | Otherwise a user could select another school's schema. |
| T2 | **Refuse requests for schools whose `schools.status` ≠ `active`** or whose `school_schemas.status` ≠ `ready` (suspended/archived schools get a maintenance page). | Suspension must actually cut access. |
| T3 | **Bind the authenticated session to the tenant.** Store `tenant_id` inside the session/JWT, and reject the request if it differs from the tenant resolved from the host. | Prevents replaying a session cookie/token of school A against school B's host. |
| T4 | **Connect as the school's own role and set `search_path = school_<code>`** for every request. With a shared pool (PgBouncer), reset the connection between schools (`DISCARD ALL`, or `RESET ROLE; RESET search_path`) and never let a connection keep one school's role or search_path for the next request. | Pool cross-contamination is the classic schema-per-tenant leak. |
| T5 | **Credentials fetched from the secrets manager at connect time** using `school_schemas.credentials_secret_ref`; cache in memory only. | No DB passwords in the master DB, config files or logs. |
| T6 | **Background jobs** (fee reminders, usage collection, migrations) iterate schools explicitly and switch role + search_path per school; a job never holds two schools' data in the same in-memory structure without tagging it. | Same leak risk outside HTTP. |
| T7 | **Object storage** paths are prefixed per tenant (`schools/<tenant_id>/…`) and served only through short-lived signed URLs; `files.storage_path` is never trusted from client input. | Files are outside the DB's isolation. |
| T8 | **Caches** (Redis etc.) use the tenant id in every key. | Same as above. |

### Inside one school: row-level scoping is application logic

Within a school schema the application must still scope data per user:

* **Parents** see only students linked through `guardians` with `access_status = 'approved'`, and only what the
  per-link flags allow (`can_view_results`, `can_view_fees`, `can_pay_fees`, `can_receive_notifications`), and only
  results whose `published_results`/`report_cards.status = 'published'`, and only documents with `visible_to_parent`.
* **Teachers** see only sections/subjects from their `teacher_subjects` (plus `sections.class_teacher_id`), and
  temporary scope granted through `staff_tasks` within `start_at … end_at`.
* **Branch scope**: `user_roles.branch_id`, `user_branches`, `user_permissions.branch_id`.
* **Permission evaluation order**: active `user_permissions` (deny wins) → `role_permissions` of the user's
  currently valid `user_roles` (`valid_from ≤ now < valid_until`) → default deny.

Optional hardening (not enabled in v1 to keep the schema portable): PostgreSQL Row-Level Security policies on
`guardians`-scoped tables using `app.current_user_id`. Recommended only once the access rules above are stable.

## 2. Database roles and least privilege

Roles are cluster-level objects, so they are **not** created by the schema files (which must run in a clean database).
Create them once per cluster / per tenant during provisioning. Template:

```sql
-- ===== MASTER DATABASE =====
CREATE ROLE sms_owner NOLOGIN;                          -- owns all objects; used only by the migration tool
CREATE ROLE sms_master_app LOGIN PASSWORD :'from_secrets_manager';
CREATE ROLE sms_router     LOGIN PASSWORD :'from_secrets_manager';   -- tenant resolver only
CREATE ROLE sms_readonly   NOLOGIN;                     -- reporting / support dashboards

REVOKE ALL ON DATABASE sms_master FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT CONNECT ON DATABASE sms_master TO sms_master_app, sms_router, sms_readonly;
GRANT USAGE ON SCHEMA public TO sms_master_app, sms_router, sms_readonly;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO sms_master_app;
REVOKE UPDATE, DELETE ON audit_logs, admin_logins FROM sms_master_app;  -- append-only
GRANT SELECT ON school_lookup TO sms_router;          -- nothing else
GRANT SELECT ON ALL TABLES IN SCHEMA public TO sms_readonly;
REVOKE SELECT ON admins, admin_sessions, admin_otp_codes FROM sms_readonly;

-- ===== EACH SHARED DATABASE (sms_shared_NN) =====
CREATE ROLE sms_provisioner LOGIN CREATEROLE PASSWORD :'from_secrets_manager';  -- creates schemas + school roles; never used by the app
REVOKE ALL ON DATABASE sms_shared_01 FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT CREATE ON DATABASE sms_shared_01 TO sms_provisioner;

-- ===== EACH SCHOOL (schema school_<code>) =====
CREATE ROLE sms_<code>_owner NOLOGIN;                           -- owns the school's tables (migrations only)
CREATE ROLE sms_<code> LOGIN PASSWORD :'generated_and_stored_in_secrets_manager' CONNECTION LIMIT 50;
GRANT CONNECT ON DATABASE sms_shared_01 TO sms_<code>;
CREATE SCHEMA school_<code> AUTHORIZATION sms_<code>_owner;
REVOKE ALL ON SCHEMA school_<code> FROM PUBLIC;
-- (load tenant_schema.sql as sms_<code>_owner with search_path = school_<code>)
GRANT USAGE ON SCHEMA school_<code> TO sms_<code>;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA school_<code> TO sms_<code>;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA school_<code> TO sms_<code>;
REVOKE UPDATE, DELETE ON school_<code>.audit_logs, school_<code>.delegated_actions, school_<code>.stock_movements FROM sms_<code>;
REVOKE DELETE ON school_<code>.payments, school_<code>.journal_entries, school_<code>.journal_lines, school_<code>.salary_payments FROM sms_<code>;
ALTER ROLE sms_<code> SET search_path = school_<code>;         -- default for every connection of this role
```

Rules:

* The school's login role is **not** the owner of its tables (so it cannot `DROP`/`ALTER`, nor disable triggers).
  Migrations run as `sms_<code>_owner` (via `SET ROLE` from the migration tool).
* `sms_<code>` must have **no** rights on any other school's schema and no `CONNECT` on the master database
  (`REVOKE ALL … FROM PUBLIC` on every schema and database is what guarantees this).
* `pg_hba.conf`: tenant roles may connect only from the application subnet, with `scram-sha-256`, over TLS (`hostssl`).

## 3. Credentials and secrets

| Item | Where | Rule |
|---|---|---|
| School role passwords | Secrets manager, referenced by `school_schemas.credentials_secret_ref` (provisioning role: `shared_databases.admin_secret_ref`) | Generated per school (≥ 32 random bytes), rotated on schedule and on staff departure; never in master tables, env files or logs. |
| Platform payment / SMS / e-mail keys | Secrets manager, `integrations.configuration_secret_ref` | `configuration` JSONB holds non-secret settings only. |
| School-owned gateway keys (JazzCash merchant, SMS) | Secrets manager under the tenant's path, `integrations.credentials_secret_ref` | The tenant app role can read only its own path (IAM policy per tenant). |
| User passwords | `users.password_hash`, `admins.password_hash` | Argon2id (preferred) or bcrypt cost ≥ 12, hashed by the application; plaintext never sent to the DB or logged. |
| Session / reset / OTP tokens | `*_sessions.session_token_hash`, `*_tokens.token_hash` | Store SHA-256 of a random token; OTPs short-lived (`expires_at`), attempts limited (`attempts`). |
| 2FA secrets | Not stored in these tables | Keep TOTP secrets encrypted with a KMS key (application-level) if 2FA is enabled. |

## 4. Sensitive personal data

| Data | Column(s) | Protection |
|---|---|---|
| Child national ID | `students.b_form_number` | Permission `students.bform.view` (`permissions.is_sensitive = true`); excluded from `student_list`; masked in exports. Consider application-level encryption + a keyed hash column for uniqueness if regulators require. |
| Adult national ID | `parents.cnic_number`, `employees.cnic_number` | Same approach. |
| Medical | `student_profiles.medical_notes`, `allergies` | Permission `students.medical.view`; never sent to parent apps of non-guardians; exclude from bulk exports by default. |
| Salary | `salaries`, `payroll_*` | Permissions `payroll.view` / `payroll.manage`; not visible to branch admins without explicit grant. |
| Contact data | `users.phone/email`, guardians | Visible to staff on a need-to-know basis; parents never see other parents' contacts. |
| Gateway payloads | `online_payments.raw_response`, `webhooks.payload` | Strip card numbers / CNIC before storing; retention policy. |

Encryption: TLS in transit (`sslmode=verify-full`), encryption at rest at the volume/cluster level, encrypted backups
(`backups.storage_path` in a private bucket with KMS), and separate backup keys per environment.

## 5. Audit and integrity

* **Append-only**: `audit_logs`, `delegated_actions`, `stock_movements` (tenant) and `audit_logs` (master)
  reject UPDATE/DELETE by trigger; also revoke the privileges (above), so even a compromised app role cannot rewrite history.
* **Actor attribution**: the application runs `SET LOCAL app.current_user_id = '<users.id>'` at the start of every
  transaction. Triggers use it for `student_status_history.changed_by`, `timetable_history.changed_by`,
  `journal_entries.posted_by`.
* **Financial integrity in the database**, not just in code: immutable confirmed payments, refunds ≤ payment,
  allocations ≤ payment, balanced and immutable posted journals, closed accounting periods. These hold even for
  direct SQL access by support staff.
* **Delegated actions** (admin acting for a teacher) go to `delegated_actions` with `performed_by`,
  `performed_for`, `staff_task_id` and a mandatory `reason`.
* **Platform staff access to a school DB** (support) must go through an audited break-glass path: a time-limited
  credential, a `audit_logs` row (`action = 'tenant.db_access'`, `tenant_id`, reason) and read-only by default.

## 5a. Manual subscription payments

* Only platform users with `payments.record` may enter payments and only those with
  `payments.verify` may mark them `succeeded`; prefer a different person from the one who recorded it.
* `proof_file_path` points to a private bucket (bank slips contain account details); serve via signed URLs only.
* Activation (`subscriptions.activate`) and every status change of a tenant are written to `audit_logs`.
* Verified payments are immutable (trigger); mistakes are corrected with `refunded`/`reversed`, never by editing.

## 6. Application-layer requirements checklist

- [ ] Tenant resolved from verified host only (T1); session bound to tenant (T3).
- [ ] Per-tenant connection pools, `DISCARD ALL` on reuse (T4).
- [ ] Parameterised queries only (no string-built SQL); ORMs configured to never interpolate identifiers from input.
- [ ] Authorisation checks for every parent/teacher endpoint against `guardians` / `teacher_subjects`.
- [ ] Rate limiting + `failed_login_count` / `locked_until` lockout; OTP attempt limits.
- [ ] Webhooks: verify signatures, record `signature_valid`, process idempotently by `(provider, event_id)`;
      only create `payments` after verifying the gateway transaction server-to-server.
- [ ] `branding.custom_css` sanitised before rendering.
- [ ] File uploads: MIME sniffing, size limits, antivirus scan, private bucket, signed URLs.
- [ ] Data export (`exports`) requires `reports.export`; files expire (`expires_at`).
- [ ] Retention jobs follow `retention_rules`.
