# Master database — table documentation

> Generated from the executed schema (PostgreSQL catalog).
> Hand-written context is in the README and the reports folder.

The master database holds only platform-wide data. It knows every school and which database and schema hold its data, but holds no school operational data.

**Tables:** 30 · **Views:** 6 · **Functions:** 5 · **Foreign keys:** 39

## Contents

- **platform_identity_access**: [admins](#admins), [admin_roles](#admin_roles), [admin_permissions](#admin_permissions), [admin_role_permissions](#admin_role_permissions), [admin_user_roles](#admin_user_roles), [admin_sessions](#admin_sessions), [admin_otp_codes](#admin_otp_codes), [admin_logins](#admin_logins)
- **tenant_registry**: [schools](#schools), [school_accounts](#school_accounts), [school_domains](#school_domains), [shared_databases](#shared_databases), [school_schemas](#school_schemas), [setup_jobs](#setup_jobs), [school_usage](#school_usage), [backups](#backups)
- **subscriptions_billing**: [plans](#plans), [plan_features](#plan_features), [subscriptions](#subscriptions), [invoices](#invoices), [invoice_lines](#invoice_lines), [payments](#payments)
- **platform_operations**: [settings](#settings), [notifications](#notifications), [announcements](#announcements), [tickets](#tickets), [ticket_messages](#ticket_messages), [audit_logs](#audit_logs), [webhooks](#webhooks), [integrations](#integrations)

## admin_logins

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `admin_logins` |
| Purpose | Login attempts of platform staff; user_id NULL when the e-mail did not match an account. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NULL |  |  |
| `attempted_email` | varchar(255) | NULL |  |  |
| `ip_address` | inet | NULL |  |  |
| `user_agent` | text | NULL |  |  |
| `status` | varchar(20) | NOT NULL |  |  |
| `failure_reason` | varchar(100) | NULL |  |  |
| `logged_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_admin_logins_user` | user_id | `admins`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_admin_logins_ip` | `btree (ip_address, logged_at DESC)` |
| `ix_admin_logins_user` | `btree (user_id, logged_at DESC)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_admin_logins_status` | `CHECK (((status)::text = ANY ((ARRAY['success'::character varying, 'failed'::character varying, 'locked'::character varying, 'two_factor_required'::character varying, 'two_factor_failed'::character varying])::text[])))` |

---

## admin_otp_codes

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `admin_otp_codes` |
| Purpose | NEW. One-time tokens (hashed) supporting email_verified_at and password reset flows. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `purpose` | varchar(30) | NOT NULL |  |  |
| `token_hash` | varchar(128) | NOT NULL |  |  |
| `expires_at` | timestamptz | NOT NULL |  |  |
| `consumed_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_admin_otp_codes_user` | user_id | `admins`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_admin_otp_codes_user` | `btree (user_id, purpose)` |
| `uq_admin_otp_codes_hash` | `btree (token_hash)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_admin_otp_codes_purpose` | `CHECK (((purpose)::text = ANY ((ARRAY['email_verification'::character varying, 'password_reset'::character varying, 'invitation'::character varying, 'two_factor_recovery'::character varying])::text[])))` |
| `uq_admin_otp_codes_hash` | `UNIQUE (token_hash)` |

---

## admin_permissions

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `admin_permissions` |
| Purpose | Atomic platform permissions, e.g. schools.create, schools.suspend, subscriptions.manage. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `module` | varchar(50) | NOT NULL |  |  |
| `permission_key` | varchar(100) | NOT NULL |  |  |
| `name` | varchar(150) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `admin_role_permissions`.permission_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_admin_permissions_key` | `btree (permission_key)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_admin_permissions_key` | `CHECK (((permission_key)::text ~ '^[a-z0-9_]+(\.[a-z0-9_]+)+$'::text))` |
| `uq_admin_permissions_key` | `UNIQUE (permission_key)` |

---

## admin_role_permissions

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `admin_role_permissions` |
| Purpose | Junction: which permissions each platform role grants. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `admin_permissions` and `admin_roles` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `role_id` | uuid | NOT NULL |  |  |
| `permission_id` | uuid | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_admin_role_permissions_permission` | permission_id | `admin_permissions`(id) | 1:N (one-to-many) | CASCADE |
| `fk_admin_role_permissions_role` | role_id | `admin_roles`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_admin_role_permissions_permission` | `btree (permission_id)` |
| `uq_admin_role_permissions` | `btree (role_id, permission_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_admin_role_permissions` | `UNIQUE (role_id, permission_id)` |

---

## admin_roles

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `admin_roles` |
| Purpose | Platform-level roles, e.g. super-admin, support-manager, billing-manager, technical-admin. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `slug` | varchar(100) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `is_system` | boolean | NOT NULL | `false` | System roles are seeded and cannot be deleted or renamed by the UI. |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `admin_role_permissions`.role_id, `admin_user_roles`.role_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_admin_roles_slug` | `btree (slug)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_admin_roles_slug` | `CHECK (((slug)::text ~ '^[a-z0-9_-]+$'::text))` |
| `uq_admin_roles_slug` | `UNIQUE (slug)` |

**Triggers**: `trg_admin_roles_updated_at` → `set_updated_at()`

---

## admin_sessions

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `admin_sessions` |
| Purpose | NEW. Active/revoked sessions of platform staff. Only a hash of the token is stored. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `session_token_hash` | varchar(128) | NOT NULL |  |  |
| `ip_address` | inet | NULL |  |  |
| `user_agent` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `last_seen_at` | timestamptz | NULL |  |  |
| `expires_at` | timestamptz | NOT NULL |  |  |
| `revoked_at` | timestamptz | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_admin_sessions_user` | user_id | `admins`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_admin_sessions_user` | `btree (user_id, expires_at)` |
| `uq_admin_sessions_token` | `btree (session_token_hash)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_admin_sessions_expiry` | `CHECK ((expires_at > created_at))` |
| `uq_admin_sessions_token` | `UNIQUE (session_token_hash)` |

---

## admin_user_roles

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `admin_user_roles` |
| Purpose | Junction: roles held by each platform user. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `admin_roles` and `admins` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `role_id` | uuid | NOT NULL |  |  |
| `assigned_by` | uuid | NULL |  |  |
| `assigned_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_admin_user_roles_assigned_by` | assigned_by | `admins`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_admin_user_roles_role` | role_id | `admin_roles`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_admin_user_roles_user` | user_id | `admins`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_admin_user_roles_role` | `btree (role_id)` |
| `uq_admin_user_roles` | `btree (user_id, role_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_admin_user_roles` | `UNIQUE (user_id, role_id)` |

---

## admins

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `admins` |
| Purpose | Staff who operate the SaaS platform (Super Admin, Support, Billing, Technical). Never school users. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(150) | NOT NULL |  |  |
| `email` | varchar(255) | NOT NULL |  | Stored lower-case; globally unique (soft-deleted rows keep their e-mail reserved). |
| `phone` | varchar(20) | NULL |  |  |
| `password_hash` | varchar(255) | NOT NULL |  | Argon2id/bcrypt hash produced by the application. Plaintext is never stored. |
| `status` | varchar(20) | NOT NULL | `'active'::character varying` |  |
| `two_factor_enabled` | boolean | NOT NULL | `false` |  |
| `failed_login_count` | smallint | NOT NULL | `0` |  |
| `locked_until` | timestamptz | NULL |  | Brute-force lockout end time; set by the application after repeated failures. |
| `email_verified_at` | timestamptz | NULL |  |  |
| `last_login_at` | timestamptz | NULL |  |  |
| `password_changed_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |
| `deleted_at` | timestamptz | NULL |  |  |

**Referenced by:** `admin_logins`.user_id, `admin_otp_codes`.user_id, `admin_sessions`.user_id, `admin_user_roles`.assigned_by, `admin_user_roles`.user_id, `announcements`.created_by, `audit_logs`.actor_id, `backups`.triggered_by, `notifications`.recipient_id, `payments`.recorded_by, `payments`.verified_by, `settings`.updated_by, `setup_jobs`.requested_by, `subscriptions`.activated_by, `ticket_messages`.sender_id, `tickets`.assigned_to

**Indexes**

| Name | Definition |
|---|---|
| `uq_admins_email` | `btree (email)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_admins_email_lower` | `CHECK (((email)::text = lower((email)::text)))` |
| `ck_admins_failed_login` | `CHECK ((failed_login_count >= 0))` |
| `ck_admins_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'inactive'::character varying, 'suspended'::character varying])::text[])))` |

**Triggers**: `trg_admins_updated_at` → `set_updated_at()`

---

## announcements

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `announcements` |
| Purpose | Platform-wide announcements shown to school admins (maintenance, releases). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `title` | varchar(200) | NOT NULL |  |  |
| `content` | text | NOT NULL |  |  |
| `target_type` | varchar(20) | NOT NULL | `'all_tenants'::character varying` |  |
| `target_filter` | jsonb | NOT NULL | `'{}'::jsonb` | e.g. {"plan_ids":[...]} or {"tenant_ids":[...]} depending on target_type. |
| `publish_at` | timestamptz | NOT NULL | `now()` |  |
| `expires_at` | timestamptz | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `created_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_announcements_created_by` | created_by | `admins`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_announcements_publish` | `btree (status, publish_at)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_announcements_dates` | `CHECK (((expires_at IS NULL) OR (expires_at > publish_at)))` |
| `ck_announcements_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'scheduled'::character varying, 'published'::character varying, 'archived'::character varying])::text[])))` |
| `ck_announcements_target` | `CHECK (((target_type)::text = ANY ((ARRAY['all_tenants'::character varying, 'plan'::character varying, 'schools'::character varying, 'platform_staff'::character varying])::text[])))` |

**Triggers**: `trg_announcements_updated_at` → `set_updated_at()`

---

## audit_logs

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `audit_logs` |
| Purpose | Append-only audit trail of platform actions. tenant_id set = tenant administration (former tenant_audit_logs, exposed via the tenant_audit_logs view). Updates/deletes blocked by trigger. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `tenant_id` | uuid | NULL |  |  |
| `actor_id` | uuid | NULL |  | NULL = system/automated action. |
| `action` | varchar(100) | NOT NULL |  |  |
| `entity_type` | varchar(100) | NOT NULL |  |  |
| `entity_id` | uuid | NULL |  |  |
| `old_values` | jsonb | NULL |  |  |
| `new_values` | jsonb | NULL |  |  |
| `metadata` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `ip_address` | inet | NULL |  |  |
| `user_agent` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_audit_logs_actor` | actor_id | `admins`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_audit_logs_tenant` | tenant_id | `schools`(id) | 0..1:N (optional one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_audit_logs_actor` | `btree (actor_id, created_at DESC)` |
| `ix_audit_logs_entity` | `btree (entity_type, entity_id)` |
| `ix_audit_logs_tenant` | `btree (tenant_id, created_at DESC) WHERE (tenant_id IS NOT NULL)` |

**Triggers**: `trg_audit_logs_append_only` → `prevent_modification()`

---

## backups

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `backups` |
| Purpose | Backup catalogue per school schema (pg_dump --schema=school_x). storage_path points at encrypted object storage. Whole shared databases are also backed up at server level. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `tenant_id` | uuid | NOT NULL |  |  |
| `backup_type` | varchar(20) | NOT NULL |  |  |
| `storage_path` | text | NULL |  |  |
| `file_size` | bigint | NULL |  |  |
| `checksum` | varchar(128) | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `triggered_by` | uuid | NULL |  |  |
| `started_at` | timestamptz | NULL |  |  |
| `completed_at` | timestamptz | NULL |  |  |
| `expires_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_backups_tenant` | tenant_id | `schools`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_backups_triggered_by` | triggered_by | `admins`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_backups_expiry` | `btree (expires_at) WHERE ((status)::text = 'completed'::text)` |
| `ix_backups_tenant` | `btree (tenant_id, created_at DESC)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_backups_completed` | `CHECK ((((status)::text <> 'completed'::text) OR ((storage_path IS NOT NULL) AND (completed_at IS NOT NULL))))` |
| `ck_backups_size` | `CHECK (((file_size IS NULL) OR (file_size >= 0)))` |
| `ck_backups_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'running'::character varying, 'completed'::character varying, 'failed'::character varying, 'expired'::character varying, 'deleted'::character varying])::text[])))` |
| `ck_backups_type` | `CHECK (((backup_type)::text = ANY ((ARRAY['full'::character varying, 'incremental'::character varying, 'schema_only'::character varying, 'manual'::character varying, 'pre_migration'::character varying])::text[])))` |

---

## integrations

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `integrations` |
| Purpose |  |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `provider` | varchar(50) | NOT NULL |  |  |
| `integration_type` | varchar(30) | NOT NULL |  |  |
| `configuration` | jsonb | NOT NULL | `'{}'::jsonb` | Non-secret settings only (endpoints, sender ids). |
| `configuration_secret_ref` | varchar(255) | NULL |  | Secrets-manager reference (was configuration_secret). API keys are never stored in the DB. |
| `status` | varchar(20) | NOT NULL | `'inactive'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Indexes**

| Name | Definition |
|---|---|
| `uq_integrations` | `btree (provider, integration_type)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_integrations_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'inactive'::character varying, 'error'::character varying])::text[])))` |
| `ck_integrations_type` | `CHECK (((integration_type)::text = ANY ((ARRAY['payment'::character varying, 'email'::character varying, 'sms'::character varying, 'whatsapp'::character varying, 'push'::character varying, 'storage'::character varying, 'dns'::character varying, 'monitoring'::character varying, 'other'::character varying])::text[])))` |
| `uq_integrations` | `UNIQUE (provider, integration_type)` |

**Triggers**: `trg_integrations_updated_at` → `set_updated_at()`

---

## invoice_lines

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `invoice_lines` |
| Purpose | NEW. Lines of a platform invoice. Per-user plan example: 420 students x 50 + 28 teachers x 100 = PKR 23,800. invoices.subtotal is kept equal to the sum of lines by trigger; lines can change only while the invoice is draft. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `invoice_id` | uuid | NOT NULL |  |  |
| `line_type` | varchar(20) | NOT NULL |  |  |
| `description` | varchar(255) | NOT NULL |  |  |
| `quantity` | integer | NOT NULL | `1` | Billable students/teachers for the period (from school_usage per the subscription count_method), or 1 for a flat fee. |
| `unit_price` | numeric(10,2) | NOT NULL |  |  |
| `amount` | numeric(12,2) | NULL | GENERATED: `((quantity) * unit_price)` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_invoice_lines_invoice` | invoice_id | `invoices`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_invoice_lines_invoice` | `btree (invoice_id)` |
| `uq_invoice_lines_seat_type` | `btree (invoice_id, line_type) WHERE ((line_type)::text = ANY ((ARRAY['flat_fee'::character varying, 'students'::character varying, 'teachers'::character varying, 'minimum_fee_topup'::character varying])::text[]))` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_invoice_lines_type` | `CHECK (((line_type)::text = ANY ((ARRAY['flat_fee'::character varying, 'students'::character varying, 'teachers'::character varying, 'minimum_fee_topup'::character varying, 'other'::character varying])::text[])))` |
| `ck_invoice_lines_values` | `CHECK (((quantity >= 0) AND (unit_price >= (0)::numeric)))` |

**Triggers**: `trg_invoice_lines_recalc` → `on_invoice_line_change()`

---

## invoices

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `invoices` |
| Purpose | Platform invoices billed to schools. Amounts are a snapshot at issue time. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `tenant_id` | uuid | NOT NULL |  |  |
| `subscription_id` | uuid | NOT NULL |  |  |
| `invoice_number` | varchar(40) | NOT NULL |  |  |
| `period_start` | date | NULL |  |  |
| `period_end` | date | NULL |  |  |
| `currency` | char(3) | NOT NULL | `'PKR'::bpchar` |  |
| `subtotal` | numeric(12,2) | NOT NULL |  |  |
| `tax_amount` | numeric(12,2) | NOT NULL | `0` |  |
| `discount_amount` | numeric(12,2) | NOT NULL | `0` |  |
| `total_amount` | numeric(12,2) | NULL | GENERATED: `((subtotal + tax_amount) - discount_amount)` | Generated: subtotal + tax_amount - discount_amount. |
| `issue_date` | date | NOT NULL | `CURRENT_DATE` |  |
| `due_date` | date | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `paid_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_invoices_subscription` | subscription_id, tenant_id | `subscriptions`(id, tenant_id) | 1:N (one-to-many) | RESTRICT |
| `fk_invoices_tenant` | tenant_id | `schools`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `invoice_lines`.invoice_id, `payments`.invoice_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_invoices_subscription` | `btree (subscription_id)` |
| `ix_invoices_tenant_status` | `btree (tenant_id, status, due_date)` |
| `uq_invoices_number` | `btree (invoice_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_invoices_amounts` | `CHECK (((subtotal >= (0)::numeric) AND (tax_amount >= (0)::numeric) AND (discount_amount >= (0)::numeric) AND (discount_amount <= (subtotal + tax_amount))))` |
| `ck_invoices_currency` | `CHECK ((currency ~ '^[A-Z]{3}$'::text))` |
| `ck_invoices_dates` | `CHECK (((due_date >= issue_date) AND ((period_end IS NULL) OR (period_start IS NULL) OR (period_end >= period_start))))` |
| `ck_invoices_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'issued'::character varying, 'partially_paid'::character varying, 'paid'::character varying, 'overdue'::character varying, 'void'::character varying, 'refunded'::character varying])::text[])))` |
| `uq_invoices_number` | `UNIQUE (invoice_number)` |

**Triggers**: `trg_invoices_updated_at` → `set_updated_at()`

---

## notifications

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `notifications` |
| Purpose | Notifications to platform staff (not to school users; those live in the school schema). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `recipient_id` | uuid | NOT NULL |  |  |
| `title` | varchar(200) | NOT NULL |  |  |
| `message` | text | NOT NULL |  |  |
| `channel` | varchar(10) | NOT NULL | `'in_app'::character varying` |  |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `sent_at` | timestamptz | NULL |  |  |
| `read_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_notifications_recipient` | recipient_id | `admins`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_notifications_recipient` | `btree (recipient_id, created_at DESC)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_notifications_channel` | `CHECK (((channel)::text = ANY ((ARRAY['in_app'::character varying, 'email'::character varying, 'sms'::character varying, 'push'::character varying])::text[])))` |
| `ck_notifications_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'sent'::character varying, 'failed'::character varying, 'read'::character varying])::text[])))` |

---

## payments

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `payments` |
| Purpose | Payments against platform invoices (1:N per invoice). Currently entered MANUALLY by platform staff for offline payments (bank transfer, cash, cheque, JazzCash/Easypaisa transfer). Corrections via refund/reversal status, never edits. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `invoice_id` | uuid | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL |  |  |
| `currency` | char(3) | NOT NULL | `'PKR'::bpchar` |  |
| `payment_method` | varchar(30) | NOT NULL |  |  |
| `transaction_reference` | varchar(100) | NULL |  | Bank/wallet transaction id or cheque number written on the slip. |
| `provider_reference` | varchar(150) | NULL |  | Payment-gateway reference. Unused while billing is manual (reserved for a future gateway). |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `paid_at` | timestamptz | NULL |  |  |
| `proof_file_path` | text | NULL |  | NEW. Uploaded bank slip / receipt image in private object storage. |
| `notes` | text | NULL |  |  |
| `recorded_by` | uuid | NULL |  | NEW. Platform user who entered the payment. |
| `verified_by` | uuid | NULL |  | NEW. Platform user who confirmed the money was received (may differ from recorded_by for segregation of duties). |
| `verified_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_payments_invoice` | invoice_id | `invoices`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_payments_recorded_by` | recorded_by | `admins`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_payments_verified_by` | verified_by | `admins`(id) | 0..1:N (optional one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_payments_invoice` | `btree (invoice_id)` |
| `ix_payments_unverified` | `btree (created_at) WHERE ((status)::text = 'pending'::text)` |
| `uq_payments_provider_ref` | `btree (payment_method, provider_reference) WHERE (provider_reference IS NOT NULL)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_payments_amount` | `CHECK ((amount > (0)::numeric))` |
| `ck_payments_method` | `CHECK (((payment_method)::text = ANY ((ARRAY['bank_transfer'::character varying, 'cash'::character varying, 'cheque'::character varying, 'jazzcash'::character varying, 'easypaisa'::character varying, 'card'::character varying, 'other'::character varying])::text[])))` |
| `ck_payments_paid` | `CHECK ((((status)::text <> 'succeeded'::text) OR (paid_at IS NOT NULL)))` |
| `ck_payments_source` | `CHECK (((recorded_by IS NOT NULL) OR (provider_reference IS NOT NULL)))` |
| `ck_payments_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'succeeded'::character varying, 'failed'::character varying, 'refunded'::character varying, 'reversed'::character varying])::text[])))` |
| `ck_payments_verified` | `CHECK ((((status)::text <> 'succeeded'::text) OR ((verified_by IS NOT NULL) AND (verified_at IS NOT NULL))))` |

**Triggers**: `trg_payments_protect` → `protect_subscription_payment()`, `trg_payments_updated_at` → `set_updated_at()`

---

## plan_features

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `plan_features` |
| Purpose | Feature flags/limits per plan (e.g. transport, library, online_payments). Enforced by the application. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `plan_id` | uuid | NOT NULL |  |  |
| `feature_key` | varchar(100) | NOT NULL |  |  |
| `is_enabled` | boolean | NOT NULL | `true` |  |
| `limit_value` | integer | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_plan_features_plan` | plan_id | `plans`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_plan_features` | `btree (plan_id, feature_key)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_plan_features_limit` | `CHECK (((limit_value IS NULL) OR (limit_value >= 0)))` |
| `uq_plan_features` | `UNIQUE (plan_id, feature_key)` |

**Triggers**: `trg_plan_features_updated_at` → `set_updated_at()`

---

## plans

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `plans` |
| Purpose | Commercial plans offered to schools. Two pricing models: flat (fixed monthly/yearly price) or per_user (per active student + per active teacher per month, e.g. PKR 50 + PKR 100). NULL limit = unlimited. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `slug` | varchar(100) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `pricing_model` | varchar(10) | NOT NULL | `'per_user'::character varying` | flat = monthly_price / yearly_price; per_user = price_per_student and price_per_teacher per month. |
| `monthly_price` | numeric(12,2) | NOT NULL | `0` |  |
| `yearly_price` | numeric(12,2) | NOT NULL | `0` |  |
| `price_per_student` | numeric(10,2) | NULL |  | per_user plans: monthly price per billable student (active, not deleted). |
| `price_per_teacher` | numeric(10,2) | NULL |  | per_user plans: monthly price per billable teacher (employee with a teacher profile, active or on leave). |
| `minimum_monthly_fee` | numeric(12,2) | NOT NULL | `0` | per_user plans: monthly floor, so very small schools still cover their fixed cost (0 = none). |
| `count_method` | varchar(12) | NOT NULL | `'peak'::character varying` | How students/teachers are counted for a month: peak = highest daily count in the period (default; cannot be reduced by deactivating users before billing), period_end = count on the last day. |
| `currency` | char(3) | NOT NULL | `'PKR'::bpchar` |  |
| `max_students` | integer | NULL |  |  |
| `max_teachers` | integer | NULL |  |  |
| `max_branches` | integer | NULL |  |  |
| `storage_limit_mb` | bigint | NULL |  |  |
| `trial_days` | integer | NOT NULL | `0` |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |
| `deleted_at` | timestamptz | NULL |  |  |

**Referenced by:** `plan_features`.plan_id, `subscriptions`.plan_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_plans_slug` | `btree (slug)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_plans_count_method` | `CHECK (((count_method)::text = ANY ((ARRAY['peak'::character varying, 'period_end'::character varying])::text[])))` |
| `ck_plans_currency` | `CHECK ((currency ~ '^[A-Z]{3}$'::text))` |
| `ck_plans_limits` | `CHECK ((((max_students IS NULL) OR (max_students >= 0)) AND ((max_teachers IS NULL) OR (max_teachers >= 0)) AND ((max_branches IS NULL) OR (max_branches >= 0)) AND ((storage_limit_mb IS NULL) OR (storage_limit_mb >= 0))))` |
| `ck_plans_prices` | `CHECK (((monthly_price >= (0)::numeric) AND (yearly_price >= (0)::numeric) AND (minimum_monthly_fee >= (0)::numeric) AND ((price_per_student IS NULL) OR (price_per_student >= (0)::numeric)) AND ((price_per_teacher IS NULL) OR (price_per_teacher >= (0)::numeric))))` |
| `ck_plans_pricing_fields` | `CHECK (((((pricing_model)::text = 'flat'::text) AND (price_per_student IS NULL) AND (price_per_teacher IS NULL)) OR (((pricing_model)::text = 'per_user'::text) AND (price_per_student IS NOT NULL) AND (price_per_teacher IS NOT NULL))))` |
| `ck_plans_pricing_model` | `CHECK (((pricing_model)::text = ANY ((ARRAY['flat'::character varying, 'per_user'::character varying])::text[])))` |
| `ck_plans_trial` | `CHECK ((trial_days >= 0))` |
| `uq_plans_slug` | `UNIQUE (slug)` |

**Triggers**: `trg_plans_updated_at` → `set_updated_at()`

---

## school_accounts

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `school_accounts` |
| Purpose | NEW. Login of the person who registered the school (school administrator). Lives in master because the school must be able to sign in and see its status before it is approved and before its schema exists. One per school for now. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `tenant_id` | uuid | NOT NULL |  | FK → `schools`.id (one account per school) |
| `name` | varchar(150) | NOT NULL |  |  |
| `email` | varchar(255) | NOT NULL |  | Sign-in email, lowercase, unique. |
| `phone` | varchar(20) | NULL |  |  |
| `password_hash` | varchar(255) | NOT NULL |  | bcrypt hash (cost 12) made by the API. Never plaintext. |
| `failed_login_count` | smallint | NOT NULL | `0` | 5 failures lock the account for 15 minutes (API). |
| `locked_until` | timestamptz | NULL |  |  |
| `last_login_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**References:** `schools` (tenant_id, ON DELETE CASCADE)

**Indexes**

| Name | Definition |
|---|---|
| `uq_school_accounts_email` | `btree (email)` (unique) |
| `uq_school_accounts_tenant` | `btree (tenant_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_school_accounts_email_lower` | `CHECK (email = lower(email))` |
| `ck_school_accounts_failed_login` | `CHECK (failed_login_count >= 0)` |
| `fk_school_accounts_tenant` | `FOREIGN KEY (tenant_id) REFERENCES schools(id) ON DELETE CASCADE` |
| `uq_school_accounts_email` | `UNIQUE (email)` |
| `uq_school_accounts_tenant` | `UNIQUE (tenant_id)` |

**Triggers**: `trg_school_accounts_updated_at` → `set_updated_at()`

---

## school_domains

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `school_domains` |
| Purpose | Hostnames that resolve to a tenant (subdomain or verified custom domain). Used by the request router. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `tenant_id` | uuid | NOT NULL |  |  |
| `domain` | varchar(253) | NOT NULL |  |  |
| `domain_type` | varchar(20) | NOT NULL |  |  |
| `is_primary` | boolean | NOT NULL | `false` | Exactly one primary per tenant (partial unique index); a primary domain must be active. |
| `verification_status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `verification_token` | varchar(128) | NULL |  |  |
| `ssl_status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `verified_at` | timestamptz | NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_school_domains_tenant` | tenant_id | `schools`(id) | 1:N (one-to-many) — at most one child where is_primary | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_school_domains_domain` | `btree (domain)` (unique) |
| `uq_school_domains_one_primary` | `btree (tenant_id) WHERE is_primary` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_school_domains_lower` | `CHECK (((domain)::text = lower((domain)::text)))` |
| `ck_school_domains_primary_active` | `CHECK (((NOT is_primary) OR is_active))` |
| `ck_school_domains_ssl` | `CHECK (((ssl_status)::text = ANY ((ARRAY['pending'::character varying, 'issued'::character varying, 'active'::character varying, 'expired'::character varying, 'failed'::character varying])::text[])))` |
| `ck_school_domains_type` | `CHECK (((domain_type)::text = ANY ((ARRAY['subdomain'::character varying, 'custom'::character varying])::text[])))` |
| `ck_school_domains_verification` | `CHECK (((verification_status)::text = ANY ((ARRAY['pending'::character varying, 'verified'::character varying, 'failed'::character varying])::text[])))` |
| `uq_school_domains_domain` | `UNIQUE (domain)` |

**Triggers**: `trg_school_domains_updated_at` → `set_updated_at()`

---

## school_schemas

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `school_schemas` |
| Purpose | Where each school's data lives: one PostgreSQL schema (created from tenant_schema.sql) inside a shared database, plus the login role that may use only that schema. One row per school. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `tenant_id` | uuid | NOT NULL |  |  |
| `shared_database_id` | uuid | NOT NULL |  |  |
| `schema_name` | varchar(63) | NOT NULL |  | e.g. school_bf001 (from schools.tenant_code). Set as search_path for every request of this school. |
| `db_role` | varchar(63) | NOT NULL |  | Login role the app uses for this school, e.g. sms_bf001 (tables are owned by sms_bf001_owner). No privileges on other schools' schemas. |
| `credentials_secret_ref` | varchar(255) | NOT NULL |  | Path/ARN of the role's password in the secrets manager (was "secret_key"). Never a password. |
| `schema_version` | varchar(30) | NULL |  | Latest tenant_schema migration applied; must match the school schema's migrations table. |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `provisioned_at` | timestamptz | NULL |  |  |
| `last_migrated_at` | timestamptz | NULL |  |  |
| `last_backup_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_school_schemas_database` | shared_database_id | `shared_databases`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_school_schemas_tenant` | tenant_id | `schools`(id) | 1:1 (one-to-zero-or-one) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_school_schemas_database` | `btree (shared_database_id, status)` |
| `ix_school_schemas_status` | `btree (status)` |
| `uq_school_schemas_role` | `btree (db_role)` (unique) |
| `uq_school_schemas_schema` | `btree (schema_name)` (unique) |
| `uq_school_schemas_tenant` | `btree (tenant_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_school_schemas_role` | `CHECK (((db_role)::text ~ '^sms_[a-z0-9_]{2,50}$'::text))` |
| `ck_school_schemas_schema` | `CHECK (((schema_name)::text ~ '^school_[a-z0-9_]{2,50}$'::text))` |
| `ck_school_schemas_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'provisioning'::character varying, 'ready'::character varying, 'migrating'::character varying, 'moving'::character varying, 'failed'::character varying, 'suspended'::character varying, 'archived'::character varying, 'dropped'::character varying])::text[])))` |
| `uq_school_schemas_role` | `UNIQUE (db_role)` |
| `uq_school_schemas_schema` | `UNIQUE (schema_name)` |
| `uq_school_schemas_tenant` | `UNIQUE (tenant_id)` |

**Triggers**: `trg_school_schemas_updated_at` → `set_updated_at()`

---

## school_usage

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `school_usage` |
| Purpose | Time series of tenant consumption snapshots: billable_students and billable_teachers (daily, used for per-user billing), storage_bytes, api_calls ... |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `tenant_id` | uuid | NOT NULL |  |  |
| `metric_key` | varchar(50) | NOT NULL |  |  |
| `metric_value` | bigint | NOT NULL |  |  |
| `recorded_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_school_usage_tenant` | tenant_id | `schools`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_school_usage_metric` | `btree (tenant_id, metric_key, recorded_at DESC)` |
| `uq_school_usage` | `btree (tenant_id, metric_key, recorded_at)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_school_usage_value` | `CHECK ((metric_value >= 0))` |
| `uq_school_usage` | `UNIQUE (tenant_id, metric_key, recorded_at)` |

---

## schools

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `schools` |
| Purpose | Registry of every school (tenant). Operational school data lives in the tenant's own database. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `school_name` | varchar(200) | NOT NULL |  |  |
| `slug` | varchar(63) | NOT NULL |  | The school's web address: brightfuture -> brightfuture.modernsms.org. 3-30 lowercase letters only (no digits or symbols); chosen at registration. Reserved names (www, admin, api ...) are refused by the API. |
| `tenant_code` | varchar(30) | NOT NULL | `'SCH' \|\| lpad(nextval('school_code_seq')::text, 5, '0')` | School ID shown to people (SCH00001, ...). Assigned by the database. |
| `contact_email` | varchar(255) | NULL |  | NEW. Registration contact used during onboarding (first School Owner invitation). Lowercase. |
| `contact_phone` | varchar(20) | NULL |  |  |
| `address` | text | NULL |  |  |
| `city` | varchar(100) | NULL |  |  |
| `estimated_students` | integer | NULL |  | Number of students given at registration (estimate, not billing data). |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` | pending → active (approved) ⇄ inactive; pending → rejected. provisioning/suspended/archived kept for later steps. |
| `status_reason` | text | NULL |  | Reason given for reject/deactivate; shown to the school. |
| `status_changed_at` | timestamptz | NULL |  |  |
| `status_changed_by` | uuid | NULL |  | FK → `admins`.id. Super Admin who last changed status. |
| `approved_at` | timestamptz | NULL |  |  |
| `approved_by` | uuid | NULL |  | FK → `admins`.id. Super Admin who approved the registration. |
| `onboarding_status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `timezone` | varchar(50) | NOT NULL | `'Asia/Karachi'::character varying` |  |
| `currency` | char(3) | NOT NULL | `'PKR'::bpchar` |  |
| `default_language` | varchar(10) | NOT NULL | `'en'::character varying` |  |
| `suspended_at` | timestamptz | NULL |  |  |
| `suspension_reason` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |
| `deleted_at` | timestamptz | NULL |  |  |

**References:** `admins` (approved_by, status_changed_by, ON DELETE RESTRICT)

**Referenced by:** `audit_logs`.tenant_id, `backups`.tenant_id, `invoices`.tenant_id, `school_accounts`.tenant_id, `school_domains`.tenant_id, `school_schemas`.tenant_id, `school_usage`.tenant_id, `setup_jobs`.tenant_id, `subscriptions`.tenant_id, `tickets`.tenant_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_schools_status` | `btree (status) WHERE (deleted_at IS NULL)` |
| `uq_schools_code` | `btree (tenant_code)` (unique) |
| `uq_schools_slug` | `btree (slug)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_schools_currency` | `CHECK ((currency ~ '^[A-Z]{3}$'::text))` |
| `ck_schools_onboarding` | `CHECK (((onboarding_status)::text = ANY ((ARRAY['pending'::character varying, 'incomplete'::character varying, 'completed'::character varying])::text[])))` |
| `ck_schools_slug` | `CHECK (((slug)::text ~ '^[a-z]{3,30}$'::text))` |
| `ck_schools_status` | `CHECK (status IN ('pending','provisioning','active','inactive','rejected','suspended','archived'))` |
| `ck_schools_approved` | `CHECK (status IN ('pending','rejected') OR (approved_at IS NOT NULL AND approved_by IS NOT NULL))` |
| `ck_schools_estimated_students` | `CHECK (estimated_students IS NULL OR estimated_students >= 0)` |
| `ck_schools_contact_email_lower` | `CHECK (contact_email IS NULL OR contact_email = lower(contact_email))` |
| `fk_schools_approved_by` | `FOREIGN KEY (approved_by) REFERENCES admins(id) ON DELETE RESTRICT` |
| `fk_schools_status_changed_by` | `FOREIGN KEY (status_changed_by) REFERENCES admins(id) ON DELETE RESTRICT` |
| `uq_schools_code` | `UNIQUE (tenant_code)` |
| `uq_schools_slug` | `UNIQUE (slug)` |

**Triggers**: `trg_schools_updated_at` → `set_updated_at()`

---

## settings

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `settings` |
| Purpose | Global key/value configuration. Secrets are NOT stored here (use integrations + secrets manager). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `setting_key` | varchar(100) | NOT NULL |  |  |
| `setting_value` | text | NULL |  |  |
| `value_type` | varchar(10) | NOT NULL | `'string'::character varying` |  |
| `description` | text | NULL |  |  |
| `updated_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_settings_updated_by` | updated_by | `admins`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `uq_settings_key` | `btree (setting_key)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_settings_type` | `CHECK (((value_type)::text = ANY ((ARRAY['string'::character varying, 'integer'::character varying, 'decimal'::character varying, 'boolean'::character varying, 'json'::character varying])::text[])))` |
| `uq_settings_key` | `UNIQUE (setting_key)` |

**Triggers**: `trg_settings_updated_at` → `set_updated_at()`

---

## setup_jobs

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `setup_jobs` |
| Purpose | Queue/history of infrastructure operations on a school: create schema, migrate, seed, backup, move to another database, suspend, etc. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `tenant_id` | uuid | NOT NULL |  |  |
| `operation` | varchar(40) | NOT NULL |  |  |
| `target_schema_version` | varchar(30) | NULL |  |  |
| `payload` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `status` | varchar(20) | NOT NULL | `'queued'::character varying` |  |
| `requested_by` | uuid | NULL |  |  |
| `started_at` | timestamptz | NULL |  |  |
| `completed_at` | timestamptz | NULL |  |  |
| `error_message` | text | NULL |  |  |
| `retry_count` | integer | NOT NULL | `0` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_setup_jobs_requested_by` | requested_by | `admins`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_setup_jobs_tenant` | tenant_id | `schools`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_setup_jobs_open` | `btree (status) WHERE ((status)::text = ANY ((ARRAY['queued'::character varying, 'running'::character varying])::text[]))` |
| `ix_setup_jobs_tenant` | `btree (tenant_id, created_at DESC)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_setup_jobs_dates` | `CHECK (((completed_at IS NULL) OR (started_at IS NULL) OR (completed_at >= started_at)))` |
| `ck_setup_jobs_operation` | `CHECK (((operation)::text = ANY ((ARRAY['create_schema'::character varying, 'run_migrations'::character varying, 'seed_defaults'::character varying, 'configure_domain'::character varying, 'issue_ssl'::character varying, 'backup'::character varying, 'restore'::character varying, 'move_schema'::character varying, 'suspend'::character varying, 'resume'::character varying, 'archive'::character varying, 'drop_schema'::character varying])::text[])))` |
| `ck_setup_jobs_retry` | `CHECK ((retry_count >= 0))` |
| `ck_setup_jobs_status` | `CHECK (((status)::text = ANY ((ARRAY['queued'::character varying, 'running'::character varying, 'succeeded'::character varying, 'failed'::character varying, 'cancelled'::character varying])::text[])))` |

**Triggers**: `trg_setup_jobs_updated_at` → `set_updated_at()`

---

## shared_databases

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `shared_databases` |
| Purpose | NEW. PostgreSQL databases that hold school schemas (schema-per-school model). A new school is placed in an active database with free capacity (see database_capacity). A dedicated database for one large school is a row with max_schools = 1. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `database_name` | varchar(63) | NOT NULL |  |  |
| `database_host` | varchar(253) | NOT NULL |  |  |
| `database_port` | integer | NOT NULL | `5432` |  |
| `max_schools` | integer | NOT NULL | `400` | Capacity in school schemas (default 400). Each schema adds ~145 tables and ~165 indexes to the catalogue. |
| `admin_secret_ref` | varchar(255) | NOT NULL |  | Secrets-manager reference for the provisioning login of this database (creates schemas and school roles). Never a password. |
| `status` | varchar(20) | NOT NULL | `'active'::character varying` | active = accepts new schools; full = no new schools; draining = schools being moved out; retired = empty. |
| `notes` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `school_schemas`.shared_database_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_shared_databases_location` | `btree (database_host, database_port, database_name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_shared_databases_capacity` | `CHECK ((max_schools >= 1))` |
| `ck_shared_databases_name` | `CHECK (((database_name)::text ~ '^[a-z_][a-z0-9_]*$'::text))` |
| `ck_shared_databases_port` | `CHECK (((database_port >= 1) AND (database_port <= 65535)))` |
| `ck_shared_databases_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'full'::character varying, 'draining'::character varying, 'retired'::character varying])::text[])))` |
| `uq_shared_databases_location` | `UNIQUE (database_host, database_port, database_name)` |

**Triggers**: `trg_shared_databases_updated_at` → `set_updated_at()`

---

## subscriptions

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `subscriptions` |
| Purpose | Subscription history per tenant (1:N over time). The live one is found via uq_subscriptions_one_live / current_subscriptions. Current process is MANUAL: school contacts the team -> row created as pending -> payment received offline and recorded -> platform user activates. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `tenant_id` | uuid | NOT NULL |  |  |
| `plan_id` | uuid | NOT NULL |  |  |
| `billing_cycle` | varchar(10) | NOT NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NULL |  |  |
| `trial_ends_at` | timestamptz | NULL |  |  |
| `grace_period_ends_at` | timestamptz | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` | pending = requested, awaiting payment/activation (not live). Paid statuses (active, past_due, grace_period) require activated_by/activated_at. |
| `pricing_model` | varchar(10) | NOT NULL |  | NEW. Agreed pricing, snapshotted from the plan on INSERT when not given; per-school negotiated rates are set here. |
| `monthly_price` | numeric(12,2) | NOT NULL |  |  |
| `yearly_price` | numeric(12,2) | NOT NULL |  |  |
| `price_per_student` | numeric(10,2) | NULL |  | NEW. Agreed monthly price per billable student (per_user plans). |
| `price_per_teacher` | numeric(10,2) | NULL |  | NEW. Agreed monthly price per billable teacher (per_user plans). |
| `minimum_monthly_fee` | numeric(12,2) | NOT NULL |  |  |
| `count_method` | varchar(12) | NOT NULL |  |  |
| `auto_renew` | boolean | NOT NULL | `false` | Default FALSE: no automatic charging while billing is manual; renewals are new manual activations. |
| `request_ticket_id` | uuid | NULL |  | NEW. Support ticket through which the school requested this subscription (optional; requests may also arrive by phone/e-mail). |
| `activated_by` | uuid | NULL |  | NEW. Platform user who manually activated the subscription after confirming payment. |
| `activated_at` | timestamptz | NULL |  |  |
| `activation_notes` | text | NULL |  |  |
| `cancelled_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_subscriptions_activated_by` | activated_by | `admins`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_subscriptions_plan` | plan_id | `plans`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_subscriptions_request_ticket` | request_ticket_id | `tickets`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_subscriptions_tenant` | tenant_id | `schools`(id) | 1:N (one-to-many) — at most one child where ((status)::text = ANY ((ARRAY['trialing'::character varying, 'active'::character varying, 'past_due'::character varying, 'grace_period'::character varying])::text[])) | RESTRICT |

**Referenced by:** `invoices`.subscription_id, tenant_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_subscriptions_pending` | `btree (created_at) WHERE ((status)::text = 'pending'::text)` |
| `ix_subscriptions_plan` | `btree (plan_id)` |
| `ix_subscriptions_renewal` | `btree (end_date) WHERE (auto_renew AND ((status)::text = ANY ((ARRAY['active'::character varying, 'trialing'::character varying])::text[])))` |
| `uq_subscriptions_id_tenant` | `btree (id, tenant_id)` (unique) |
| `uq_subscriptions_one_live` | `btree (tenant_id) WHERE ((status)::text = ANY ((ARRAY['trialing'::character varying, 'active'::character varying, 'past_due'::character varying, 'grace_period'::character varying])::text[]))` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_subscriptions_activation` | `CHECK ((((status)::text <> ALL ((ARRAY['active'::character varying, 'past_due'::character varying, 'grace_period'::character varying])::text[])) OR ((activated_by IS NOT NULL) AND (activated_at IS NOT NULL))))` |
| `ck_subscriptions_cycle` | `CHECK (((billing_cycle)::text = ANY ((ARRAY['monthly'::character varying, 'yearly'::character varying])::text[])))` |
| `ck_subscriptions_cycle_model` | `CHECK ((((pricing_model)::text = 'flat'::text) OR ((billing_cycle)::text = 'monthly'::text)))` |
| `ck_subscriptions_dates` | `CHECK (((end_date IS NULL) OR (end_date >= start_date)))` |
| `ck_subscriptions_pricing` | `CHECK ((((pricing_model)::text = ANY ((ARRAY['flat'::character varying, 'per_user'::character varying])::text[])) AND ((count_method)::text = ANY ((ARRAY['peak'::character varying, 'period_end'::character varying])::text[])) AND (monthly_price >= (0)::numeric) AND (yearly_price >= (0)::numeric) AND (minimum_monthly_fee >= (0)::numeric) AND ((((pricing_model)::text = 'flat'::text) AND (price_per_student IS NULL) AND (price_per_teacher IS NULL)) OR (((pricing_model)::text = 'per_user'::text) AND (price_per_student >= (0)::numeric) AND (price_per_teacher >= (0)::numeric)))))` |
| `ck_subscriptions_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'trialing'::character varying, 'active'::character varying, 'past_due'::character varying, 'grace_period'::character varying, 'suspended'::character varying, 'cancelled'::character varying, 'expired'::character varying])::text[])))` |
| `uq_subscriptions_id_tenant` | `UNIQUE (id, tenant_id)` |

**Triggers**: `trg_subscriptions_fill_pricing` → `fill_subscription_pricing()`, `trg_subscriptions_updated_at` → `set_updated_at()`

---

## ticket_messages

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `ticket_messages` |
| Purpose | Conversation on a ticket. Sender is a platform user (FK) or a tenant user (logical id only). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `ticket_id` | uuid | NOT NULL |  |  |
| `sender_type` | varchar(20) | NOT NULL |  |  |
| `sender_id` | uuid | NULL |  |  |
| `sender_tenant_user_id` | uuid | NULL |  |  |
| `message` | text | NOT NULL |  |  |
| `attachment_path` | text | NULL |  |  |
| `is_internal_note` | boolean | NOT NULL | `false` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_ticket_messages_sender` | sender_id | `admins`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_ticket_messages_ticket` | ticket_id | `tickets`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_ticket_messages_ticket` | `btree (ticket_id, created_at)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_ticket_messages_internal` | `CHECK (((NOT is_internal_note) OR ((sender_type)::text = 'platform_user'::text)))` |
| `ck_ticket_messages_sender` | `CHECK (((((sender_type)::text = 'tenant_user'::text) AND (sender_id IS NULL)) OR (((sender_type)::text = 'platform_user'::text) AND (sender_tenant_user_id IS NULL)) OR (((sender_type)::text = 'system'::text) AND (sender_id IS NULL) AND (sender_tenant_user_id IS NULL))))` |
| `ck_ticket_messages_sender_type` | `CHECK (((sender_type)::text = ANY ((ARRAY['platform_user'::character varying, 'tenant_user'::character varying, 'system'::character varying])::text[])))` |

---

## tickets

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `tickets` |
| Purpose | Support requests raised by schools, including subscription requests (category = subscription) while billing is manual. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `ticket_number` | varchar(30) | NOT NULL |  |  |
| `tenant_id` | uuid | NOT NULL |  |  |
| `opened_by_tenant_user_id` | uuid | NULL |  | Logical reference to users.id in the school's schema (no cross-database FK). Name/e-mail snapshotted alongside. |
| `opened_by_name` | varchar(150) | NULL |  |  |
| `opened_by_email` | varchar(255) | NULL |  |  |
| `subject` | varchar(255) | NOT NULL |  |  |
| `description` | text | NOT NULL |  |  |
| `category` | varchar(30) | NULL |  |  |
| `priority` | varchar(10) | NOT NULL | `'medium'::character varying` |  |
| `status` | varchar(20) | NOT NULL | `'open'::character varying` |  |
| `assigned_to` | uuid | NULL |  |  |
| `resolved_at` | timestamptz | NULL |  |  |
| `closed_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_tickets_assigned_to` | assigned_to | `admins`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_tickets_tenant` | tenant_id | `schools`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `subscriptions`.request_ticket_id, `ticket_messages`.ticket_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_tickets_assignee` | `btree (assigned_to, status) WHERE ((status)::text <> ALL ((ARRAY['resolved'::character varying, 'closed'::character varying])::text[]))` |
| `ix_tickets_tenant` | `btree (tenant_id, status)` |
| `uq_tickets_number` | `btree (ticket_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_tickets_priority` | `CHECK (((priority)::text = ANY ((ARRAY['low'::character varying, 'medium'::character varying, 'high'::character varying, 'urgent'::character varying])::text[])))` |
| `ck_tickets_status` | `CHECK (((status)::text = ANY ((ARRAY['open'::character varying, 'in_progress'::character varying, 'waiting_on_customer'::character varying, 'resolved'::character varying, 'closed'::character varying])::text[])))` |
| `uq_tickets_number` | `UNIQUE (ticket_number)` |

**Triggers**: `trg_tickets_updated_at` → `set_updated_at()`

---

## webhooks

| Property | Description |
|---|---|
| Database | Master |
| Table Name | `webhooks` |
| Purpose | Inbound webhooks (payment gateways etc.). UNIQUE(provider,event_id) gives idempotent processing. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `provider` | varchar(50) | NOT NULL |  |  |
| `event_id` | varchar(150) | NOT NULL |  |  |
| `event_type` | varchar(100) | NULL |  |  |
| `payload` | jsonb | NOT NULL |  |  |
| `signature_valid` | boolean | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'received'::character varying` |  |
| `error_message` | text | NULL |  |  |
| `received_at` | timestamptz | NOT NULL | `now()` |  |
| `processed_at` | timestamptz | NULL |  |  |

**Indexes**

| Name | Definition |
|---|---|
| `ix_webhooks_pending` | `btree (status, received_at) WHERE ((status)::text = ANY ((ARRAY['received'::character varying, 'failed'::character varying])::text[]))` |
| `uq_webhooks` | `btree (provider, event_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_webhooks_status` | `CHECK (((status)::text = ANY ((ARRAY['received'::character varying, 'processing'::character varying, 'processed'::character varying, 'failed'::character varying, 'ignored'::character varying])::text[])))` |
| `uq_webhooks` | `UNIQUE (provider, event_id)` |

---

## Views

| View | Purpose |
|---|---|
| `billing_preview` | Expected charge this month per live subscription: flat price, or students x rate + teachers x rate (not below minimum_monthly_fee). Used to prepare the monthly invoice. |
| `current_subscriptions` | Live subscription for each tenant (at most one, enforced by uq_subscriptions_one_live). |
| `database_capacity` | Schools per shared database and free slots. New school -> the active database with the most free_slots; none left -> create a new shared database. |
| `pending_activations` | Platform-admin worklist while billing is manual: requested subscriptions with invoiced vs verified-paid amounts. |
| `school_lookup` | Lookup used by the tenant resolver middleware: host name -> database + schema + role. Grant SELECT to the router role only. |
| `tenant_audit_logs` | Compatibility view of the original 3.12 tenant_audit_logs (tenant-scoped rows of audit_logs). |

## Functions

| Function | Purpose |
|---|---|
| `fill_subscription_pricing()` |  |
| `on_invoice_line_change()` |  |
| `prevent_modification()` |  |
| `protect_subscription_payment()` |  |
| `set_updated_at()` | Keeps updated_at current on every UPDATE. |
