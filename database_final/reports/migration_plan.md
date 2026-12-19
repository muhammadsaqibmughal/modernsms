# Migration plan

What was supplied was a **specification**, not a running database, so there is no live data to convert yet. This plan
therefore covers (1) every difference between the specification and the final schema, so code written against the spec
can be adapted, (2) how to provision and evolve school schemas, and (3) how to migrate if a prototype database built
from the spec already holds data.

## 1. Table-level changes

| Change | Spec table(s) | Final | Compatibility |
|---|---|---|---|
| Merged | 3.12 `tenant_audit_logs` | `audit_logs` (`tenant_id` now nullable) | View `tenant_audit_logs` (read) |
| Merged | 8.9 `employee_salary_history` | `salaries` | View `employee_salary_history` (read) |
| Merged | 10.6 `attendance_settings` | `settings` (`category = 'attendance'`) | View `attendance_settings` (read) |
| Merged | 17.1 `parent_app_settings`, 17.2 `teacher_app_settings` | `app_features` (`app_type`) | Views with the original names (read) |
| Merged | 17.4 `student_documents_access` | `student_documents` (+ `visible_to_parent`, `published_by`, `published_at`) | View `student_documents_access` (read) |
| New | — | `admin_sessions`, `admin_otp_codes`, `invoice_lines`, `shared_databases` (master); `migrations`, `otp_codes`, `app_features` (tenant) | — |
| Replaced | 3.8 `tenant_databases` | `school_schemas` (one schema per school) + `shared_databases` (the databases that hold them) | — |

The compatibility views are read-only. Writes must target the underlying table.

**Renames.** Tables, views and some foreign-key columns were renamed to short everyday names (for example
`fee_invoices` → `invoices`, `student_attendance` → `attendance`, `academic_session_id` → `session_id`). This plan
already uses the final names.
A prototype built from the spec is migrated with `ALTER TABLE … RENAME TO …` / `RENAME COLUMN`, which keeps data,
keys and indexes.

## 2. Field-level changes

### Master

| Table | Added | Modified | Removed (replacement) |
|---|---|---|---|
| admins | two_factor_enabled, failed_login_count, locked_until, password_changed_at, created_at, updated_at, deleted_at | email lower-case CHECK | — |
| admin_roles / admin_permissions | created_at (+ updated_at on roles) | slug / key format CHECK | — |
| admin_user_roles | assigned_at | assigned_by nullable (SET NULL when assigner removed) | — |
| schools | contact_email, contact_phone, address, city, estimated_students, status_reason, status_changed_at, status_changed_by, approved_at, approved_by, suspended_at, suspension_reason, updated_at, deleted_at | slug = the school's web address, 3-30 letters only (`master/changes/2026-12-19_school_addresses.sql`); currency CHAR(3); `tenant_code` (School ID) defaults to SCH00001… from `school_code_seq`; status gains `inactive` and `rejected`; active requires approval (`ck_schools_approved`) | **database_id** (use `school_schemas.tenant_id`), **subscription_id** (use `current_subscriptions`) |
| school_accounts (**new**) | tenant_id (1:1), name, email, phone, password_hash (bcrypt), failed_login_count, locked_until, last_login_at, timestamps | — | — |
| school_domains | verification_token, created_at, updated_at | domain lower-case; ENUM values defined | — |
| tenant_databases → **school_schemas** | shared_database_id, schema_name, db_role, last_migrated_at, created_at, updated_at | **secret_key → credentials_secret_ref**; now describes a schema in a shared database | **database_name, database_host, database_port, database_username** (moved to `shared_databases`; username → `db_role`) |
| shared_databases (**new**) | database_name, database_host, database_port, max_schools, admin_secret_ref, status, notes | — | — |
| setup_jobs | target_schema_version, payload, requested_by, created_at, updated_at | operation is an enumerated list (`create_schema`, `move_schema`, `drop_schema` …) | — |
| backups | checksum, triggered_by, created_at | — | — |
| plans | pricing_model, price_per_student, price_per_teacher, minimum_monthly_fee, count_method, created_at, updated_at, deleted_at | currency CHAR(3); flat vs per_user rules enforced by CHECK | — |
| plan_features | created_at, updated_at | UNIQUE (plan_id, feature_key) | — |
| subscriptions | pricing_model, monthly_price, yearly_price, price_per_student, price_per_teacher, minimum_monthly_fee, count_method (agreed prices), request_ticket_id, activated_by, activated_at, activation_notes, cancelled_at, created_at, updated_at | status gains `pending` (new default); `auto_renew` default FALSE; paid statuses require manual activation | — |
| invoices | period_start, period_end, currency, issue_date, paid_at, created_at, updated_at | **total_amount is GENERATED** (subtotal + tax − discount) | — |
| payments | currency, proof_file_path, notes, recorded_by, verified_by, verified_at, created_at, updated_at | payment_method enumerated; `succeeded` requires verification | — |
| settings | description, updated_by, timestamps | — | — |
| notifications | sent_at, read_at | — | — |
| announcements | target_filter, expires_at, status, created_by, timestamps | — | — |
| tickets | ticket_number, opened_by_tenant_user_id, opened_by_name, opened_by_email, category, resolved_at, closed_at, timestamps | — | — |
| ticket_messages | sender_type, sender_tenant_user_id, is_internal_note, created_at | sender_id nullable (platform users only) | — |
| audit_logs | tenant_id, old_values, new_values, user_agent | actor_id nullable (system actions) | — |
| webhooks | event_type, signature_valid, error_message, received_at | — | — |
| integrations | integration_type, configuration, timestamps | **configuration_secret → configuration_secret_ref** | — |
| admin_logins | attempted_email, user_agent, failure_reason | user_id nullable | — |

### Tenant (main items; every table also gained `created_at`/`updated_at` where it is mutable)

| Table | Added | Modified | Removed (replacement) |
|---|---|---|---|
| *13 tables with `status BOOLEAN`* (departments, roles, classes, sections, subjects, teacher_subjects, grading_scales, fee_heads, fee_structures, student_fees, devices, rooms, notification_templates) | — | **`status` → `is_active`** | — |
| users | failed_login_count, locked_until, deleted_at | password_hash nullable only while `status = 'pending'`; email/username lower-case; phone format | — |
| school, branding | singleton (one-row guarantee) | — | — |
| branches | is_main, deleted_at | branch_head_id FK added after employees | — |
| permissions | is_sensitive | — | — |
| devices | device_identifier, app_type | — | — |
| employees | leaving_date, cnic_number, deleted_at | user_id nullable (staff without login) | **basic_salary** (use `salaries` / `current_salaries`) |
| salaries | reason, changed_by | absorbs employee_salary_history | — |
| students | deleted_at | **full_name GENERATED**; last_name nullable | — |
| admissions | session_id, student_id, reviewed_at | (requested_class_id, branch_id) composite FK | — |
| enrollments | end_date, created_by | composite FKs; uniqueness policy (see review §2) | — |
| promotions | promotion_type, created_at | — | — |
| transfers | transfer_type, destination_school | to_branch_id required for internal transfers | — |
| student_documents | verified_at, visible_to_parent, published_by, published_at | absorbs student_documents_access | — |
| attendance | **attendance_date** | — | — |
| timetable_slots | period_type | class_subject_id / teacher_subject_id nullable for breaks | — |
| timetable_history | timetable_id, change_type | timetable_slot_id nullable (deleted slots) | — |
| substitutions | staff_task_id | — | — |
| exams | grading_scale_id | — | — |
| exam_schedules | section_id | — | — |
| exam_registrations | roll_number | — | — |
| marks | attendance_status, approved_at | **obtained_marks GENERATED** | — |
| report_cards | file_path | — | — |
| fee_heads | account_id | — | — |
| invoices | — | **total_amount, balance_amount GENERATED**; subtotal & paid_amount trigger-maintained | — |
| invoice_items | — | **total_amount GENERATED** | — |
| payments | paid_by_parent_id | collected_by nullable for online payments | — |
| online_payments | invoice_id | — | — |
| payment_reminders | channel | — | — |
| refunds | refund_method | — | — |
| journal_entries | reversal_of_id, posted_by, posted_at | — | — |
| journal_lines | branch_id | NUMERIC(14,2) | — |
| transactions | — | journal_entry_id nullable | — |
| payslips | — | **net_salary GENERATED** | — |
| leave_balances | — | **remaining_days GENERATED** | — |
| announcements | target_filter | — | — |
| conversations | student_id | — | — |
| conversation_members | left_at, last_read_at, is_muted | — | — |
| messages | deleted_at | — | — |
| submissions | submitted_by | — | — |
| books | publication_year, language | — | — |
| book_copies, book_loans | acquired_date; status | — | — |
| route_stops | pickup_time | — | — |
| vehicle_maintenance | expense_id | — | — |
| gps_logs | speed_kmh | — | — |
| suppliers | ntn_number, is_active | — | — |
| purchase_orders / items | created_by, approved_by; received_quantity, line_total (GENERATED) | total_amount trigger-maintained | — |
| asset_assignments | assigned_by | — | — |
| integrations | — | **credentials_secret_key → credentials_secret_ref** | — |
| webhooks | signature_valid, error_message | — | — |
| exports | error_message, completed_at, created_at | — | — |
| consents | ip_address | — | — |
| delegated_actions | staff_task_id | — | — |

Application impact of GENERATED columns: they must be omitted from INSERT/UPDATE column lists (PostgreSQL rejects
writes to them). ORMs need the column marked read-only/generated.

## 3. Provisioning a new school (schema-per-school)

**Onboarding before provisioning (built).** The school registers on the web app: one transaction creates
`schools` (status `pending`, School ID from `school_code_seq`) and `school_accounts` (bcrypt password) and writes
`audit_logs` `school.registered`. The Super Admin dashboard approves (pending → active), rejects (pending →
rejected), deactivates (active → inactive) or activates (inactive → active); each change is a conditional update
(only from the allowed status) plus an `audit_logs` row `school.<action>` with the reason. The steps below
(schema creation, seeding) are the next development step and will run as part of approval.

Driven by `setup_jobs` rows; every step is idempotent so a failed job can be retried (`retry_count`).

1. `INSERT schools (status = 'pending')`, `school_domains` (default subdomain, `verification_status = 'verified'`).
2. Job `create_schema`:
   * pick the `active` shared database with the most `free_slots` in `database_capacity`; if none has room, platform
     staff create a new database (`sms_shared_NN`) and add a `shared_databases` row first;
   * derive names from `schools.tenant_code`: schema `school_<code>`, roles `sms_<code>` (login) and
     `sms_<code>_owner` (no login). Only `[a-z0-9_]` is allowed; the CHECKs on `school_schemas` enforce it and the job
     also quotes every name with `format('%I', …)`;
   * generate a random password for `sms_<code>`, store it in the secrets manager;
   * connect to the shared database as the provisioning role (`shared_databases.admin_secret_ref`) and, in one
     transaction, run the role/schema/grant block from `security_review.md` §2 with `tenant_schema.sql` loaded as
     `sms_<code>_owner` and `search_path = school_<code>`. Roles, schema and tables are all
     transactional in PostgreSQL, so if anything fails nothing is left behind and the job can simply retry;
   * insert `school_schemas (status = 'provisioning', schema_name, db_role, credentials_secret_ref, shared_database_id)`.
3. Verify: `SELECT max(version) FROM school_<code>.migrations`; set `school_schemas.schema_version`,
   `provisioned_at`, `last_migrated_at`, `status = 'ready'`.
4. Job `seed_defaults`: permissions catalogue, system roles + role_permissions, default `settings`,
   `app_features`, `app_settings` (3 rows), grading scale, leave types, chart of accounts,
   `notification_templates`; `school` (school_code = `schools.tenant_code`) and `branding`;
   first `branches` row (`is_main`); first owner user (status `pending`) + invitation token. Runs as `sms_<code>`.
5. Subscription — **manual process (current)**, see §3a. A trial may be started by inserting `subscriptions (status = 'trialing')`;
   then `schools.status = 'active'`, `onboarding_status = 'incomplete'`.
6. Write `audit_logs` (`tenant.provisioned`).

## 3a. Manual subscription billing (current process)

There is no payment gateway for now. Schools contact the team, pay offline, and platform staff activate the
subscription by hand. The master schema records each step so the process is auditable:

| Step | Who | Data |
|---|---|---|
| 1. School asks for a plan (phone, e-mail, or a support ticket with `category = 'subscription'`) | Platform staff | `subscriptions` row, `status = 'pending'` (not live), optional `request_ticket_id` |
| 2. Quote / invoice sent to the school | Billing staff | `invoices` (`status = 'issued'`), amounts snapshotted |
| 3. Money arrives (bank transfer, cash, cheque, JazzCash/Easypaisa transfer) | Billing staff | `payments` with `recorded_by`, `transaction_reference`, `proof_file_path` (bank slip), `status = 'pending'` |
| 4. Payment confirmed against the bank statement | Billing staff (ideally a second person) | `status = 'succeeded'`, `paid_at`, `verified_by`, `verified_at` — required by CHECK; amounts then immutable |
| 5. Invoice settled | Billing staff | `invoices.status = 'paid'`, `paid_at` |
| 6. Subscription activated | Platform admin with `subscriptions.activate` | `status = 'active'`, `start_date`/`end_date`, `activated_by`, `activated_at`, `activation_notes` — required by CHECK |
| 7. Tenant switched on | Platform admin | `schools.status = 'active'` + `audit_logs` row (`subscription.activate`) |

Worklist: `pending_activations` shows pending subscriptions with invoiced vs verified-paid amounts.
Renewal: `auto_renew` defaults to FALSE; a scheduled job lists subscriptions whose `end_date` is near so staff can
contact the school, and moves unpaid ones to `grace_period` → `suspended`/`expired`.

Suggested platform permissions to seed: `subscriptions.view`, `subscriptions.create`, `subscriptions.activate`,
`invoices.manage`, `payments.record`, `payments.verify`.

**Adding a gateway later needs no redesign:** `provider_reference` (unique per method), `webhooks` and
`integrations` already exist; gateway payments set `provider_reference` instead of `recorded_by` (the CHECK
`ck_payments_source` accepts either). The same applies to school fee collection in school schemas:
`online_payments`, `webhooks` and `integrations` simply stay empty while schools collect fees
at the counter / by bank deposit.

## 3b. Subscription pricing: flat or per user

| Model | How the monthly charge is worked out | Billing cycle |
|---|---|---|
| `flat` | `monthly_price` (or `yearly_price` for yearly billing) | monthly or yearly |
| `per_user` | billable students x `price_per_student` + billable teachers x `price_per_teacher`, never below `minimum_monthly_fee` | monthly |

Example plan: PKR 50 per student, PKR 100 per teacher. A school with 420 students and 28 teachers pays
420 x 50 + 28 x 100 = **PKR 23,800** for the month.

1. **Plans** (`plans`) hold the list price. When a subscription is created, its agreed prices are copied from the plan
   onto `subscriptions` (trigger), where a negotiated rate for one school can be set. Changing a plan's price
   later never changes what existing schools pay.
2. **Counting** - every day a platform job reads each school's `billable_counts` view (school schema) and writes
   `billable_students` / `billable_teachers` rows into `school_usage` (master). Billable student = active, not
   deleted; billable teacher = employee with a teacher profile, active or on leave.
3. **Count method** - `peak` (default): the highest daily count in the month, so deactivating students just before
   billing does not reduce the bill; `period_end`: the count on the last day.
4. **Preview** - `billing_preview` shows the expected charge for the current month for every live subscription.
5. **Invoice** - at month end staff create a draft `invoices` row with `invoice_lines` (one `students` line, one
   `teachers` line, and a `minimum_fee_topup` line if needed). The invoice subtotal is kept equal to the lines by
   trigger; lines are locked once the invoice is issued. Payment and activation then follow §3a.
6. Plan limits (`max_students`, `max_teachers`) still work for both models; leave them NULL for unlimited.

## 3c. Moving a school to another database

Used when a shared database is full or a large school buys a database of its own (`shared_databases.max_schools = 1`).
Job `move_schema`: set `school_schemas.status = 'moving'` (router shows a short maintenance page) →
`pg_dump --schema=school_<code>` from the old database → restore into the new one → create the role grants there →
compare row counts → update `school_schemas.shared_database_id` → `status = 'ready'` → drop the old schema after a
backup and a rollback window. Schema and role names stay the same, so nothing else changes.

## 4. Evolving the schema across all school schemas

* Migrations are versioned files (`V1.0.1__…sql`), applied by one tool (Flyway / Sqitch / a custom runner) that records
  `migrations` in each school schema and mirrors the version into `master.school_schemas.schema_version`.
  The runner loops over `school_schemas` (status `ready`), and for each one runs `SET ROLE sms_<code>_owner;
  SET search_path = school_<code>` and applies the pending files in one transaction. New functions created by a
  migration must also get `SET search_path = school_<code>, pg_temp` (repeat the PART 3 block of `tenant_schema.sql`).
* **Expand → migrate → contract**: (1) add new nullable columns/tables and keep old ones; deploy code that writes both;
  (2) backfill per tenant; (3) only after every tenant reports the new version, remove the old columns in a later release.
  This keeps the application compatible with schools at version *n* and *n+1* during a rolling migration.
* Roll out in waves (internal test tenant → 5 % → all), one `run_migrations` job per school, with
  `school_schemas.status = 'migrating'` during the run. The router serves a maintenance page for a tenant only while
  its own migration runs.
* Each migration runs in a transaction (all DDL here is transactional in PostgreSQL). Long operations
  (`CREATE INDEX CONCURRENTLY`, large backfills) run as separate non-transactional steps with their own version entry.
* Take a `pre_migration` backup (`backups.backup_type`, `pg_dump --schema=school_<code>`) per school before destructive steps.
* CI check: run all migrations from zero on a clean DB **and** compare the catalog (tables, columns, constraints, indexes) with a DB created
  from the latest `tenant_schema.sql`; they must be identical (prevents drift between template and migrations).

## 5. If a prototype database built from the spec already holds data

Order of operations (per school; for a shared single-DB prototype, rows are split by school into one schema each):

| Step | Action | Rollback |
|---|---|---|
| 0 | Full backup; record row counts per table. | Restore backup. |
| 1 | Provision a **new** school schema (§3); never alter the old database in place. | Drop the new schema. |
| 2 | Copy reference data (branches, sessions, classes, sections, subjects, roles, permissions). | — |
| 3 | Copy `users`; lower-case e-mails; normalise phones; detect duplicates **before** loading (the unique indexes will reject them). | — |
| 4 | Copy people/academics in FK order (employees → students → parents → guardians → enrollments …). Rows that violate the new composite FKs (e.g. enrollment section not in class) are written to a rejects table for manual correction instead of being dropped. | — |
| 5 | Salary: `employee_salary_history` ∪ `salaries` ∪ `employees.basic_salary` → `salaries`, de-duplicated by `(employee_id, effective_from)`; close open periods so they don't overlap (trigger). | — |
| 6 | Settings merges: `attendance_settings` → `settings(category='attendance')`; `parent_app_settings` / `teacher_app_settings` → `app_features`; `student_documents_access` → `student_documents` (match on student + file_path, else insert). | — |
| 7 | Money: insert invoices **without** generated columns; insert items (subtotal recomputes); insert payments as `pending`, then allocations, then set payment status to the original (paid_amount recomputes). Compare every invoice's recomputed `paid_amount`/`balance_amount` with the old values; differences are reported, not overwritten. | — |
| 8 | Journals: insert entries as `draft`, insert lines, then `UPDATE … SET status = 'posted'` (balance check runs). Unbalanced legacy entries stay `draft` and are reported. | — |
| 9 | Validate: row counts, FK-orphan report, financial totals per period (old vs new), spot-check 20 students end-to-end. | — |
| 10 | Mark the new `school_schemas` row `ready` and point the school's traffic at it. | **Rollback = keep serving from the old database** (kept read-only, not dropped, for at least one billing cycle). |

Destructive operations (dropping the old database, removing compatibility views, contracting columns) are scheduled only
after the rollback window closes, and always after a fresh backup.

## 6. Future evolutions already anticipated

* **Partitioning** of `gps_logs`, `audit_logs`, `notifications`, `delivery_logs`,
  `attendance` by month when a tenant exceeds ~10 M rows in one of them. `gps_logs`, `audit_logs`
  and `delivery_logs` are not referenced by any FK, so they convert with `CREATE TABLE … PARTITION BY RANGE` + data
  copy without touching other tables. `notifications` (referenced by `delivery_logs`) and `attendance`
  (referenced by `period_attendance`, `attendance_corrections`) need their primary key widened to include the
  partition column (`(id, created_at)` / `(id, attendance_date)`) and the referencing FKs widened accordingly;
  `attendance` already carries `attendance_date` on every row, so this is a mechanical change.
* **UUIDv7** keys on PostgreSQL 18 (`DEFAULT uuidv7()`) for better index locality on high-insert tables — a
  default change only, no data migration.
* **Global parent identity** (one parent login across schools): add `global_identities` + `identity_tenant_links` in
  master; tenant `users` unchanged.
