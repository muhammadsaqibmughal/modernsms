-- =============================================================================
-- ModernSMS - MASTER (CENTRAL / PLATFORM) DATABASE SCHEMA
-- File:     master_schema.sql
-- Engine:   PostgreSQL 15 or later (uses NULLS NOT DISTINCT, gen_random_uuid())
-- Purpose:  Platform-wide data only: platform staff, RBAC, tenant registry,
--           domain + database/schema routing, provisioning, usage, backups,
--           subscriptions and platform billing, support, platform audit.
--           NO school operational data lives here (see tenant_schema.sql).
-- Tenancy:  SCHEMA-PER-SCHOOL. Each school gets its own PostgreSQL schema
--           (school_<code>) inside a shared database; shared_databases lists
--           those databases and school_schemas says where each school lives.
--
-- Conventions
--   * snake_case, plural table names, UUID primary keys named "id".
--   * Enumerations are VARCHAR + CHECK (not PG ENUM types) so that values can
--     be added with a simple, transactional migration and ERD tools read them.
--   * All timestamps are TIMESTAMPTZ (stored UTC; tenant timezone is display).
--   * FKs: UUID keys are immutable, so ON UPDATE is NO ACTION (default).
--   * Money is NUMERIC(12,2) + an ISO-4217 currency code.
--   * created_at / updated_at on mutable tables; updated_at maintained by the
--     set_updated_at() trigger (PART 2). deleted_at = soft delete.
--   * No secrets in this database: only *_secret_ref columns that point into an
--     external secrets manager (Vault / AWS Secrets Manager / Azure Key Vault).
--
-- Layout
--   PART 1  Tables, keys, constraints, indexes, comments  (pure DDL, ERD-safe)
--   PART 2  Functions, triggers, views                    (PL/pgSQL)
--   ERD tools that cannot parse PL/pgSQL can import PART 1 alone, or use
--   master_schema.dbml.
-- =============================================================================

SET client_min_messages = warning;

-- =============================================================================
-- PART 1 - TABLES
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 3.1 admins
-- -----------------------------------------------------------------------------
CREATE TABLE admins (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    name                VARCHAR(150) NOT NULL,
    email               VARCHAR(255) NOT NULL,
    phone               VARCHAR(20),
    password_hash       VARCHAR(255) NOT NULL,
    status              VARCHAR(20)  NOT NULL DEFAULT 'active',
    two_factor_enabled  BOOLEAN      NOT NULL DEFAULT FALSE,
    failed_login_count  SMALLINT     NOT NULL DEFAULT 0,
    locked_until        TIMESTAMPTZ,
    email_verified_at   TIMESTAMPTZ,
    last_login_at       TIMESTAMPTZ,
    password_changed_at TIMESTAMPTZ,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    deleted_at          TIMESTAMPTZ,
    CONSTRAINT pk_admins PRIMARY KEY (id),
    CONSTRAINT ck_admins_status CHECK (status IN ('active','inactive','suspended')),
    CONSTRAINT ck_admins_email_lower CHECK (email = lower(email)),
    CONSTRAINT ck_admins_failed_login CHECK (failed_login_count >= 0)
);
CREATE UNIQUE INDEX uq_admins_email ON admins (email);
COMMENT ON TABLE  admins IS 'Staff who operate the SaaS platform (Super Admin, Support, Billing, Technical). Never school users.';
COMMENT ON COLUMN admins.email IS 'Stored lower-case; globally unique (soft-deleted rows keep their e-mail reserved).';
COMMENT ON COLUMN admins.password_hash IS 'Argon2id/bcrypt hash produced by the application. Plaintext is never stored.';
COMMENT ON COLUMN admins.locked_until IS 'Brute-force lockout end time; set by the application after repeated failures.';

-- -----------------------------------------------------------------------------
-- 3.2 admin_roles
-- -----------------------------------------------------------------------------
CREATE TABLE admin_roles (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    name        VARCHAR(100) NOT NULL,
    slug        VARCHAR(100) NOT NULL,
    description TEXT,
    is_system   BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_admin_roles PRIMARY KEY (id),
    CONSTRAINT uq_admin_roles_slug UNIQUE (slug),
    CONSTRAINT ck_admin_roles_slug CHECK (slug ~ '^[a-z0-9_-]+$')
);
COMMENT ON TABLE  admin_roles IS 'Platform-level roles, e.g. super-admin, support-manager, billing-manager, technical-admin.';
COMMENT ON COLUMN admin_roles.is_system IS 'System roles are seeded and cannot be deleted or renamed by the UI.';

-- -----------------------------------------------------------------------------
-- 3.3 admin_permissions
-- -----------------------------------------------------------------------------
CREATE TABLE admin_permissions (
    id             UUID         NOT NULL DEFAULT gen_random_uuid(),
    module         VARCHAR(50)  NOT NULL,
    permission_key VARCHAR(100) NOT NULL,
    name           VARCHAR(150) NOT NULL,
    description    TEXT,
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_admin_permissions PRIMARY KEY (id),
    CONSTRAINT uq_admin_permissions_key UNIQUE (permission_key),
    CONSTRAINT ck_admin_permissions_key CHECK (permission_key ~ '^[a-z0-9_]+(\.[a-z0-9_]+)+$')
);
COMMENT ON TABLE  admin_permissions IS 'Atomic platform permissions, e.g. schools.create, schools.suspend, subscriptions.manage.';

-- -----------------------------------------------------------------------------
-- 3.4 admin_role_permissions  (M:N roles <-> permissions)
-- -----------------------------------------------------------------------------
CREATE TABLE admin_role_permissions (
    id            UUID        NOT NULL DEFAULT gen_random_uuid(),
    role_id       UUID        NOT NULL,
    permission_id UUID        NOT NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_admin_role_permissions PRIMARY KEY (id),
    CONSTRAINT uq_admin_role_permissions UNIQUE (role_id, permission_id),
    CONSTRAINT fk_admin_role_permissions_role FOREIGN KEY (role_id)
        REFERENCES admin_roles (id) ON DELETE CASCADE,
    CONSTRAINT fk_admin_role_permissions_permission FOREIGN KEY (permission_id)
        REFERENCES admin_permissions (id) ON DELETE CASCADE
);
CREATE INDEX ix_admin_role_permissions_permission ON admin_role_permissions (permission_id);
COMMENT ON TABLE admin_role_permissions IS 'Junction: which permissions each platform role grants.';

-- -----------------------------------------------------------------------------
-- 3.5 admin_user_roles  (M:N users <-> roles)
-- -----------------------------------------------------------------------------
CREATE TABLE admin_user_roles (
    id          UUID        NOT NULL DEFAULT gen_random_uuid(),
    user_id     UUID        NOT NULL,
    role_id     UUID        NOT NULL,
    assigned_by UUID,
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_admin_user_roles PRIMARY KEY (id),
    CONSTRAINT uq_admin_user_roles UNIQUE (user_id, role_id),
    CONSTRAINT fk_admin_user_roles_user FOREIGN KEY (user_id)
        REFERENCES admins (id) ON DELETE CASCADE,
    CONSTRAINT fk_admin_user_roles_role FOREIGN KEY (role_id)
        REFERENCES admin_roles (id) ON DELETE RESTRICT,
    CONSTRAINT fk_admin_user_roles_assigned_by FOREIGN KEY (assigned_by)
        REFERENCES admins (id) ON DELETE SET NULL
);
CREATE INDEX ix_admin_user_roles_role ON admin_user_roles (role_id);
COMMENT ON TABLE admin_user_roles IS 'Junction: roles held by each platform user.';

-- -----------------------------------------------------------------------------
-- NEW admin_sessions  (session revocation for platform staff)
-- -----------------------------------------------------------------------------
CREATE TABLE admin_sessions (
    id                 UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id            UUID         NOT NULL,
    session_token_hash VARCHAR(128) NOT NULL,
    ip_address         INET,
    user_agent         TEXT,
    created_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    last_seen_at       TIMESTAMPTZ,
    expires_at         TIMESTAMPTZ  NOT NULL,
    revoked_at         TIMESTAMPTZ,
    CONSTRAINT pk_admin_sessions PRIMARY KEY (id),
    CONSTRAINT uq_admin_sessions_token UNIQUE (session_token_hash),
    CONSTRAINT fk_admin_sessions_user FOREIGN KEY (user_id)
        REFERENCES admins (id) ON DELETE CASCADE,
    CONSTRAINT ck_admin_sessions_expiry CHECK (expires_at > created_at)
);
CREATE INDEX ix_admin_sessions_user ON admin_sessions (user_id, expires_at);
COMMENT ON TABLE  admin_sessions IS 'NEW. Active/revoked sessions of platform staff. Only a hash of the token is stored.';

-- -----------------------------------------------------------------------------
-- NEW admin_otp_codes  (e-mail verification / password reset)
-- -----------------------------------------------------------------------------
CREATE TABLE admin_otp_codes (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id     UUID         NOT NULL,
    purpose     VARCHAR(30)  NOT NULL,
    token_hash  VARCHAR(128) NOT NULL,
    expires_at  TIMESTAMPTZ  NOT NULL,
    consumed_at TIMESTAMPTZ,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_admin_otp_codes PRIMARY KEY (id),
    CONSTRAINT uq_admin_otp_codes_hash UNIQUE (token_hash),
    CONSTRAINT fk_admin_otp_codes_user FOREIGN KEY (user_id)
        REFERENCES admins (id) ON DELETE CASCADE,
    CONSTRAINT ck_admin_otp_codes_purpose CHECK (purpose IN ('email_verification','password_reset','invitation','two_factor_recovery'))
);
CREATE INDEX ix_admin_otp_codes_user ON admin_otp_codes (user_id, purpose);
COMMENT ON TABLE admin_otp_codes IS 'NEW. One-time tokens (hashed) supporting email_verified_at and password reset flows.';

-- -----------------------------------------------------------------------------
-- 4.1 plans   (created before schools/subscriptions)
-- -----------------------------------------------------------------------------
CREATE TABLE plans (
    id               UUID          NOT NULL DEFAULT gen_random_uuid(),
    name             VARCHAR(100)  NOT NULL,
    slug             VARCHAR(100)  NOT NULL,
    description      TEXT,
    pricing_model    VARCHAR(10)   NOT NULL DEFAULT 'per_user',
    monthly_price    NUMERIC(12,2) NOT NULL DEFAULT 0,
    yearly_price     NUMERIC(12,2) NOT NULL DEFAULT 0,
    price_per_student   NUMERIC(10,2),
    price_per_teacher   NUMERIC(10,2),
    minimum_monthly_fee NUMERIC(12,2) NOT NULL DEFAULT 0,
    count_method     VARCHAR(12)   NOT NULL DEFAULT 'peak',
    currency         CHAR(3)       NOT NULL DEFAULT 'PKR',
    max_students     INTEGER,
    max_teachers     INTEGER,
    max_branches     INTEGER,
    storage_limit_mb BIGINT,
    trial_days       INTEGER       NOT NULL DEFAULT 0,
    is_active        BOOLEAN       NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ   NOT NULL DEFAULT now(),
    deleted_at       TIMESTAMPTZ,
    CONSTRAINT pk_plans PRIMARY KEY (id),
    CONSTRAINT uq_plans_slug UNIQUE (slug),
    CONSTRAINT ck_plans_prices CHECK (monthly_price >= 0 AND yearly_price >= 0 AND minimum_monthly_fee >= 0
        AND (price_per_student IS NULL OR price_per_student >= 0) AND (price_per_teacher IS NULL OR price_per_teacher >= 0)),
    CONSTRAINT ck_plans_pricing_model CHECK (pricing_model IN ('flat','per_user')),
    -- flat: fixed monthly_price/yearly_price; per_user: price_per_student x students + price_per_teacher x teachers
    CONSTRAINT ck_plans_pricing_fields CHECK (
        (pricing_model = 'flat'     AND price_per_student IS NULL AND price_per_teacher IS NULL)
     OR (pricing_model = 'per_user' AND price_per_student IS NOT NULL AND price_per_teacher IS NOT NULL)),
    CONSTRAINT ck_plans_count_method CHECK (count_method IN ('peak','period_end')),
    CONSTRAINT ck_plans_limits CHECK (
        (max_students IS NULL OR max_students >= 0) AND (max_teachers IS NULL OR max_teachers >= 0)
        AND (max_branches IS NULL OR max_branches >= 0) AND (storage_limit_mb IS NULL OR storage_limit_mb >= 0)),
    CONSTRAINT ck_plans_trial CHECK (trial_days >= 0),
    CONSTRAINT ck_plans_currency CHECK (currency ~ '^[A-Z]{3}$')
);
COMMENT ON TABLE  plans IS 'Commercial plans offered to schools. Two pricing models: flat (fixed monthly/yearly price) or per_user (per active student + per active teacher per month, e.g. PKR 50 + PKR 100). NULL limit = unlimited.';
COMMENT ON COLUMN plans.pricing_model IS 'flat = monthly_price / yearly_price; per_user = price_per_student and price_per_teacher per month.';
COMMENT ON COLUMN plans.price_per_student IS 'per_user plans: monthly price per billable student (active, not deleted).';
COMMENT ON COLUMN plans.price_per_teacher IS 'per_user plans: monthly price per billable teacher (employee with a teacher profile, active or on leave).';
COMMENT ON COLUMN plans.minimum_monthly_fee IS 'per_user plans: monthly floor, so very small schools still cover their fixed cost (0 = none).';
COMMENT ON COLUMN plans.count_method IS 'How students/teachers are counted for a month: peak = highest daily count in the period (default; cannot be reduced by deactivating users before billing), period_end = count on the last day.';

-- -----------------------------------------------------------------------------
-- 4.2 plan_features
-- -----------------------------------------------------------------------------
CREATE TABLE plan_features (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    plan_id     UUID         NOT NULL,
    feature_key VARCHAR(100) NOT NULL,
    is_enabled  BOOLEAN      NOT NULL DEFAULT TRUE,
    limit_value INTEGER,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_plan_features PRIMARY KEY (id),
    CONSTRAINT uq_plan_features UNIQUE (plan_id, feature_key),
    CONSTRAINT fk_plan_features_plan FOREIGN KEY (plan_id)
        REFERENCES plans (id) ON DELETE CASCADE,
    CONSTRAINT ck_plan_features_limit CHECK (limit_value IS NULL OR limit_value >= 0)
);
COMMENT ON TABLE plan_features IS 'Feature flags/limits per plan (e.g. transport, library, online_payments). Enforced by the application.';

-- -----------------------------------------------------------------------------
-- 3.6 schools
-- -----------------------------------------------------------------------------
-- Human-readable School ID: SCH00001, SCH00002 ... assigned by the database on registration
CREATE SEQUENCE school_code_seq START 1;

CREATE TABLE schools (
    id                UUID         NOT NULL DEFAULT gen_random_uuid(),
    school_name       VARCHAR(200) NOT NULL,
    slug              VARCHAR(63)  NOT NULL,
    tenant_code       VARCHAR(30)  NOT NULL DEFAULT ('SCH' || lpad(nextval('school_code_seq')::text, 5, '0')),
    contact_email     VARCHAR(255),
    contact_phone     VARCHAR(20),
    address           TEXT,
    city              VARCHAR(100),
    estimated_students INTEGER,
    status            VARCHAR(20)  NOT NULL DEFAULT 'pending',
    status_reason     TEXT,
    status_changed_at TIMESTAMPTZ,
    status_changed_by UUID,
    approved_at       TIMESTAMPTZ,
    approved_by       UUID,
    onboarding_status VARCHAR(20)  NOT NULL DEFAULT 'pending',
    timezone          VARCHAR(50)  NOT NULL DEFAULT 'Asia/Karachi',
    currency          CHAR(3)      NOT NULL DEFAULT 'PKR',
    default_language  VARCHAR(10)  NOT NULL DEFAULT 'en',
    suspended_at      TIMESTAMPTZ,
    suspension_reason TEXT,
    created_at        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    deleted_at        TIMESTAMPTZ,
    CONSTRAINT pk_schools PRIMARY KEY (id),
    CONSTRAINT uq_schools_slug UNIQUE (slug),
    CONSTRAINT uq_schools_code UNIQUE (tenant_code),
    CONSTRAINT ck_schools_slug CHECK (slug ~ '^[a-z]{3,30}$'),
    CONSTRAINT fk_schools_status_changed_by FOREIGN KEY (status_changed_by)
        REFERENCES admins (id) ON DELETE RESTRICT,
    CONSTRAINT fk_schools_approved_by FOREIGN KEY (approved_by)
        REFERENCES admins (id) ON DELETE RESTRICT,
    CONSTRAINT ck_schools_status CHECK (status IN ('pending','provisioning','active','inactive','rejected','suspended','archived')),
    -- a school can only be (or have been) live after a platform admin approved it
    CONSTRAINT ck_schools_approved CHECK (status IN ('pending','rejected') OR (approved_at IS NOT NULL AND approved_by IS NOT NULL)),
    CONSTRAINT ck_schools_estimated_students CHECK (estimated_students IS NULL OR estimated_students >= 0),
    CONSTRAINT ck_schools_contact_email_lower CHECK (contact_email IS NULL OR contact_email = lower(contact_email)),
    CONSTRAINT ck_schools_onboarding CHECK (onboarding_status IN ('pending','incomplete','completed')),
    CONSTRAINT ck_schools_currency CHECK (currency ~ '^[A-Z]{3}$')
);
CREATE INDEX ix_schools_status ON schools (status) WHERE deleted_at IS NULL;
ALTER SEQUENCE school_code_seq OWNED BY schools.tenant_code;
COMMENT ON TABLE  schools IS 'Registry of every school (tenant). Operational school data lives in the school''s own schema.';
COMMENT ON COLUMN schools.tenant_code IS 'Unique human-readable School ID (SCH00001 ...), assigned automatically on registration. Also used to name the school schema (school_sch00001).';
COMMENT ON COLUMN schools.status IS 'Onboarding/access state: pending (registered, waiting for approval), active (approved, may use the dashboard), inactive (deactivated by a platform admin), rejected (registration refused). provisioning/suspended/archived are reserved for later steps. Enforced by the API on every school request.';
COMMENT ON COLUMN schools.status_reason IS 'NEW. Reason given with the last status change (rejection or deactivation reason shown to the school).';
COMMENT ON COLUMN schools.status_changed_by IS 'NEW. Platform admin who made the last status change. Full history is in audit_logs.';
COMMENT ON COLUMN schools.approved_by IS 'NEW. Platform admin who approved the registration.';
COMMENT ON COLUMN schools.slug IS 'The school''s web address: brightfuture -> brightfuture.modernsms.org. 3-30 lowercase letters only (no digits or symbols); chosen at registration. Reserved names (www, admin, api ...) are refused by the API.';
COMMENT ON COLUMN schools.contact_email IS 'NEW. Registration contact used during onboarding (first School Owner invitation).';

-- -----------------------------------------------------------------------------
-- 3.7 school_domains
-- -----------------------------------------------------------------------------
CREATE TABLE school_domains (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    tenant_id           UUID         NOT NULL,
    domain              VARCHAR(253) NOT NULL,
    domain_type         VARCHAR(20)  NOT NULL,
    is_primary          BOOLEAN      NOT NULL DEFAULT FALSE,
    verification_status VARCHAR(20)  NOT NULL DEFAULT 'pending',
    verification_token  VARCHAR(128),
    ssl_status          VARCHAR(20)  NOT NULL DEFAULT 'pending',
    verified_at         TIMESTAMPTZ,
    is_active           BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_school_domains PRIMARY KEY (id),
    CONSTRAINT uq_school_domains_domain UNIQUE (domain),
    CONSTRAINT fk_school_domains_tenant FOREIGN KEY (tenant_id)
        REFERENCES schools (id) ON DELETE CASCADE,
    CONSTRAINT ck_school_domains_lower CHECK (domain = lower(domain)),
    CONSTRAINT ck_school_domains_type CHECK (domain_type IN ('subdomain','custom')),
    CONSTRAINT ck_school_domains_verification CHECK (verification_status IN ('pending','verified','failed')),
    CONSTRAINT ck_school_domains_ssl CHECK (ssl_status IN ('pending','issued','active','expired','failed')),
    CONSTRAINT ck_school_domains_primary_active CHECK (NOT is_primary OR is_active)
);
CREATE UNIQUE INDEX uq_school_domains_one_primary ON school_domains (tenant_id) WHERE is_primary;
COMMENT ON TABLE  school_domains IS 'Hostnames that resolve to a tenant (subdomain or verified custom domain). Used by the request router.';
COMMENT ON COLUMN school_domains.is_primary IS 'Exactly one primary per tenant (partial unique index); a primary domain must be active.';

-- -----------------------------------------------------------------------------
-- 3.7a school_accounts (NEW) - the school administrator's login at registration time
-- -----------------------------------------------------------------------------
CREATE TABLE school_accounts (
    id                 UUID         NOT NULL DEFAULT gen_random_uuid(),
    tenant_id          UUID         NOT NULL,
    name               VARCHAR(150) NOT NULL,
    email              VARCHAR(255) NOT NULL,
    phone              VARCHAR(20),
    password_hash      VARCHAR(255) NOT NULL,
    failed_login_count SMALLINT     NOT NULL DEFAULT 0,
    locked_until       TIMESTAMPTZ,
    last_login_at      TIMESTAMPTZ,
    created_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_school_accounts PRIMARY KEY (id),
    CONSTRAINT uq_school_accounts_email UNIQUE (email),
    CONSTRAINT uq_school_accounts_tenant UNIQUE (tenant_id),
    CONSTRAINT fk_school_accounts_tenant FOREIGN KEY (tenant_id)
        REFERENCES schools (id) ON DELETE CASCADE,
    CONSTRAINT ck_school_accounts_email_lower CHECK (email = lower(email)),
    CONSTRAINT ck_school_accounts_failed_login CHECK (failed_login_count >= 0)
);
COMMENT ON TABLE  school_accounts IS 'NEW. Login of the person who registered the school (school administrator). Lives in master because the school must be able to sign in and see its status before it is approved and before its schema exists. One per school for now.';
COMMENT ON COLUMN school_accounts.password_hash IS 'bcrypt hash (cost 12) made by the API. Never plaintext.';

-- -----------------------------------------------------------------------------
-- 3.8a shared_databases (NEW)  - PostgreSQL databases that hold school schemas
-- -----------------------------------------------------------------------------
CREATE TABLE shared_databases (
    id                   UUID         NOT NULL DEFAULT gen_random_uuid(),
    database_name        VARCHAR(63)  NOT NULL,
    database_host        VARCHAR(253) NOT NULL,
    database_port        INTEGER      NOT NULL DEFAULT 5432,
    max_schools          INTEGER      NOT NULL DEFAULT 400,
    admin_secret_ref     VARCHAR(255) NOT NULL,
    status               VARCHAR(20)  NOT NULL DEFAULT 'active',
    notes                TEXT,
    created_at           TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_shared_databases PRIMARY KEY (id),
    CONSTRAINT uq_shared_databases_location UNIQUE (database_host, database_port, database_name),
    CONSTRAINT ck_shared_databases_port CHECK (database_port BETWEEN 1 AND 65535),
    CONSTRAINT ck_shared_databases_name CHECK (database_name ~ '^[a-z_][a-z0-9_]*$'),
    CONSTRAINT ck_shared_databases_capacity CHECK (max_schools >= 1),
    CONSTRAINT ck_shared_databases_status CHECK (status IN ('active','full','draining','retired'))
);
COMMENT ON TABLE  shared_databases IS 'NEW. PostgreSQL databases that hold school schemas (schema-per-school model). A new school is placed in an active database with free capacity (see database_capacity). A dedicated database for one large school is a row with max_schools = 1.';
COMMENT ON COLUMN shared_databases.max_schools IS 'Capacity in school schemas (default 400). Each schema adds ~145 tables and ~165 indexes to the catalogue.';
COMMENT ON COLUMN shared_databases.admin_secret_ref IS 'Secrets-manager reference for the provisioning login of this database (creates schemas and school roles). Never a password.';
COMMENT ON COLUMN shared_databases.status IS 'active = accepts new schools; full = no new schools; draining = schools being moved out; retired = empty.';

-- -----------------------------------------------------------------------------
-- 3.8 school_schemas  (1:1 with schools) - was tenant_databases in the spec
-- -----------------------------------------------------------------------------
CREATE TABLE school_schemas (
    id                     UUID         NOT NULL DEFAULT gen_random_uuid(),
    tenant_id              UUID         NOT NULL,
    shared_database_id     UUID         NOT NULL,
    schema_name            VARCHAR(63)  NOT NULL,
    db_role                VARCHAR(63)  NOT NULL,
    credentials_secret_ref VARCHAR(255) NOT NULL,
    schema_version         VARCHAR(30),
    status                 VARCHAR(20)  NOT NULL DEFAULT 'pending',
    provisioned_at         TIMESTAMPTZ,
    last_migrated_at       TIMESTAMPTZ,
    last_backup_at         TIMESTAMPTZ,
    created_at             TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at             TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_school_schemas PRIMARY KEY (id),
    CONSTRAINT uq_school_schemas_tenant UNIQUE (tenant_id),
    -- names are globally unique so a schema can move to another database without renaming
    CONSTRAINT uq_school_schemas_schema UNIQUE (schema_name),
    CONSTRAINT uq_school_schemas_role UNIQUE (db_role),
    CONSTRAINT fk_school_schemas_tenant FOREIGN KEY (tenant_id)
        REFERENCES schools (id) ON DELETE RESTRICT,
    CONSTRAINT fk_school_schemas_database FOREIGN KEY (shared_database_id)
        REFERENCES shared_databases (id) ON DELETE RESTRICT,
    -- strict identifier rules: these names are used in CREATE SCHEMA / CREATE ROLE by the provisioning job
    CONSTRAINT ck_school_schemas_schema CHECK (schema_name ~ '^school_[a-z0-9_]{2,50}$'),
    CONSTRAINT ck_school_schemas_role CHECK (db_role ~ '^sms_[a-z0-9_]{2,50}$'),
    CONSTRAINT ck_school_schemas_status CHECK (status IN ('pending','provisioning','ready','migrating','moving','failed','suspended','archived','dropped'))
);
CREATE INDEX ix_school_schemas_database ON school_schemas (shared_database_id, status);
CREATE INDEX ix_school_schemas_status ON school_schemas (status);
COMMENT ON TABLE  school_schemas IS 'Where each school''s data lives: one PostgreSQL schema (created from tenant_schema.sql) inside a shared database, plus the login role that may use only that schema. One row per school.';
COMMENT ON COLUMN school_schemas.schema_name IS 'e.g. school_bf001 (from schools.tenant_code). Set as search_path for every request of this school.';
COMMENT ON COLUMN school_schemas.db_role IS 'Login role the app uses for this school, e.g. sms_bf001 (tables are owned by sms_bf001_owner). No privileges on other schools'' schemas.';
COMMENT ON COLUMN school_schemas.credentials_secret_ref IS 'Path/ARN of the role''s password in the secrets manager (was "secret_key"). Never a password.';
COMMENT ON COLUMN school_schemas.schema_version IS 'Latest tenant_schema migration applied; must match the school schema''s migrations table.';

-- -----------------------------------------------------------------------------
-- 3.9 setup_jobs
-- -----------------------------------------------------------------------------
CREATE TABLE setup_jobs (
    id                    UUID        NOT NULL DEFAULT gen_random_uuid(),
    tenant_id             UUID        NOT NULL,
    operation             VARCHAR(40) NOT NULL,
    target_schema_version VARCHAR(30),
    payload               JSONB       NOT NULL DEFAULT '{}'::jsonb,
    status                VARCHAR(20) NOT NULL DEFAULT 'queued',
    requested_by          UUID,
    started_at            TIMESTAMPTZ,
    completed_at          TIMESTAMPTZ,
    error_message         TEXT,
    retry_count           INTEGER     NOT NULL DEFAULT 0,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_setup_jobs PRIMARY KEY (id),
    CONSTRAINT fk_setup_jobs_tenant FOREIGN KEY (tenant_id)
        REFERENCES schools (id) ON DELETE CASCADE,
    CONSTRAINT fk_setup_jobs_requested_by FOREIGN KEY (requested_by)
        REFERENCES admins (id) ON DELETE SET NULL,
    CONSTRAINT ck_setup_jobs_operation CHECK (operation IN (
        'create_schema','run_migrations','seed_defaults','configure_domain','issue_ssl',
        'backup','restore','move_schema','suspend','resume','archive','drop_schema')),
    CONSTRAINT ck_setup_jobs_status CHECK (status IN ('queued','running','succeeded','failed','cancelled')),
    CONSTRAINT ck_setup_jobs_retry CHECK (retry_count >= 0),
    CONSTRAINT ck_setup_jobs_dates CHECK (completed_at IS NULL OR started_at IS NULL OR completed_at >= started_at)
);
CREATE INDEX ix_setup_jobs_tenant ON setup_jobs (tenant_id, created_at DESC);
CREATE INDEX ix_setup_jobs_open ON setup_jobs (status) WHERE status IN ('queued','running');
COMMENT ON TABLE setup_jobs IS 'Queue/history of infrastructure operations on a school: create schema, migrate, seed, backup, move to another database, suspend, etc.';

-- -----------------------------------------------------------------------------
-- 3.10 school_usage
-- -----------------------------------------------------------------------------
CREATE TABLE school_usage (
    id           UUID        NOT NULL DEFAULT gen_random_uuid(),
    tenant_id    UUID        NOT NULL,
    metric_key   VARCHAR(50) NOT NULL,
    metric_value BIGINT      NOT NULL,
    recorded_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_school_usage PRIMARY KEY (id),
    CONSTRAINT uq_school_usage UNIQUE (tenant_id, metric_key, recorded_at),
    CONSTRAINT fk_school_usage_tenant FOREIGN KEY (tenant_id)
        REFERENCES schools (id) ON DELETE CASCADE,
    CONSTRAINT ck_school_usage_value CHECK (metric_value >= 0)
);
CREATE INDEX ix_school_usage_metric ON school_usage (tenant_id, metric_key, recorded_at DESC);
COMMENT ON TABLE  school_usage IS 'Time series of tenant consumption snapshots: billable_students and billable_teachers (daily, used for per-user billing), storage_bytes, api_calls ...';

-- -----------------------------------------------------------------------------
-- 3.11 backups
-- -----------------------------------------------------------------------------
CREATE TABLE backups (
    id           UUID        NOT NULL DEFAULT gen_random_uuid(),
    tenant_id    UUID        NOT NULL,
    backup_type  VARCHAR(20) NOT NULL,
    storage_path TEXT,
    file_size    BIGINT,
    checksum     VARCHAR(128),
    status       VARCHAR(20) NOT NULL DEFAULT 'pending',
    triggered_by UUID,
    started_at   TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    expires_at   TIMESTAMPTZ,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_backups PRIMARY KEY (id),
    CONSTRAINT fk_backups_tenant FOREIGN KEY (tenant_id)
        REFERENCES schools (id) ON DELETE RESTRICT,
    CONSTRAINT fk_backups_triggered_by FOREIGN KEY (triggered_by)
        REFERENCES admins (id) ON DELETE SET NULL,
    CONSTRAINT ck_backups_type CHECK (backup_type IN ('full','incremental','schema_only','manual','pre_migration')),
    CONSTRAINT ck_backups_status CHECK (status IN ('pending','running','completed','failed','expired','deleted')),
    CONSTRAINT ck_backups_size CHECK (file_size IS NULL OR file_size >= 0),
    CONSTRAINT ck_backups_completed CHECK (status <> 'completed' OR (storage_path IS NOT NULL AND completed_at IS NOT NULL))
);
CREATE INDEX ix_backups_tenant ON backups (tenant_id, created_at DESC);
CREATE INDEX ix_backups_expiry ON backups (expires_at) WHERE status = 'completed';
COMMENT ON TABLE  backups IS 'Backup catalogue per school schema (pg_dump --schema=school_x). storage_path points at encrypted object storage. Whole shared databases are also backed up at server level.';

-- -----------------------------------------------------------------------------
-- 4.3 subscriptions
-- -----------------------------------------------------------------------------
CREATE TABLE subscriptions (
    id                   UUID        NOT NULL DEFAULT gen_random_uuid(),
    tenant_id            UUID        NOT NULL,
    plan_id              UUID        NOT NULL,
    billing_cycle        VARCHAR(10) NOT NULL,
    start_date           DATE        NOT NULL,
    end_date             DATE,
    trial_ends_at        TIMESTAMPTZ,
    grace_period_ends_at TIMESTAMPTZ,
    status               VARCHAR(20) NOT NULL DEFAULT 'pending',
    -- agreed prices: left out on INSERT they are copied from the plan (trigger); may be set per school
    -- (negotiated rates); later plan price changes do not affect existing subscriptions
    pricing_model        VARCHAR(10)   NOT NULL,
    monthly_price        NUMERIC(12,2) NOT NULL,
    yearly_price         NUMERIC(12,2) NOT NULL,
    price_per_student    NUMERIC(10,2),
    price_per_teacher    NUMERIC(10,2),
    minimum_monthly_fee  NUMERIC(12,2) NOT NULL,
    count_method         VARCHAR(12)   NOT NULL,
    auto_renew           BOOLEAN     NOT NULL DEFAULT FALSE,
    request_ticket_id    UUID,
    activated_by         UUID,
    activated_at         TIMESTAMPTZ,
    activation_notes     TEXT,
    cancelled_at         TIMESTAMPTZ,
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_subscriptions PRIMARY KEY (id),
    CONSTRAINT uq_subscriptions_id_tenant UNIQUE (id, tenant_id),
    CONSTRAINT fk_subscriptions_tenant FOREIGN KEY (tenant_id)
        REFERENCES schools (id) ON DELETE RESTRICT,
    CONSTRAINT fk_subscriptions_plan FOREIGN KEY (plan_id)
        REFERENCES plans (id) ON DELETE RESTRICT,
    CONSTRAINT fk_subscriptions_activated_by FOREIGN KEY (activated_by)
        REFERENCES admins (id) ON DELETE RESTRICT,
    CONSTRAINT ck_subscriptions_cycle CHECK (billing_cycle IN ('monthly','yearly')),
    CONSTRAINT ck_subscriptions_status CHECK (status IN ('pending','trialing','active','past_due','grace_period','suspended','cancelled','expired')),
    CONSTRAINT ck_subscriptions_dates CHECK (end_date IS NULL OR end_date >= start_date),
    CONSTRAINT ck_subscriptions_pricing CHECK (
        pricing_model IN ('flat','per_user') AND count_method IN ('peak','period_end')
        AND monthly_price >= 0 AND yearly_price >= 0 AND minimum_monthly_fee >= 0
        AND ((pricing_model = 'flat'     AND price_per_student IS NULL AND price_per_teacher IS NULL)
          OR (pricing_model = 'per_user' AND price_per_student >= 0 AND price_per_teacher >= 0))),
    -- per-user prices are monthly; flat plans may be billed monthly or yearly
    CONSTRAINT ck_subscriptions_cycle_model CHECK (pricing_model = 'flat' OR billing_cycle = 'monthly'),
    -- manual activation: a paid subscription can only be live once a platform user has activated it
    CONSTRAINT ck_subscriptions_activation CHECK (
        status NOT IN ('active','past_due','grace_period') OR (activated_by IS NOT NULL AND activated_at IS NOT NULL))
);
-- At most one "live" subscription per tenant. Replaces the circular schools.subscription_id.
CREATE UNIQUE INDEX uq_subscriptions_one_live ON subscriptions (tenant_id)
    WHERE status IN ('trialing','active','past_due','grace_period');
CREATE INDEX ix_subscriptions_plan ON subscriptions (plan_id);
CREATE INDEX ix_subscriptions_renewal ON subscriptions (end_date) WHERE auto_renew AND status IN ('active','trialing');
CREATE INDEX ix_subscriptions_pending ON subscriptions (created_at) WHERE status = 'pending';
COMMENT ON TABLE  subscriptions IS 'Subscription history per tenant (1:N over time). The live one is found via uq_subscriptions_one_live / current_subscriptions. Current process is MANUAL: school contacts the team -> row created as pending -> payment received offline and recorded -> platform user activates.';
COMMENT ON COLUMN subscriptions.status IS 'pending = requested, awaiting payment/activation (not live). Paid statuses (active, past_due, grace_period) require activated_by/activated_at.';
COMMENT ON COLUMN subscriptions.auto_renew IS 'Default FALSE: no automatic charging while billing is manual; renewals are new manual activations.';
COMMENT ON COLUMN subscriptions.request_ticket_id IS 'NEW. Support ticket through which the school requested this subscription (optional; requests may also arrive by phone/e-mail).';
COMMENT ON COLUMN subscriptions.activated_by IS 'NEW. Platform user who manually activated the subscription after confirming payment.';
COMMENT ON COLUMN subscriptions.pricing_model IS 'NEW. Agreed pricing, snapshotted from the plan on INSERT when not given; per-school negotiated rates are set here.';
COMMENT ON COLUMN subscriptions.price_per_student IS 'NEW. Agreed monthly price per billable student (per_user plans).';
COMMENT ON COLUMN subscriptions.price_per_teacher IS 'NEW. Agreed monthly price per billable teacher (per_user plans).';

-- -----------------------------------------------------------------------------
-- 4.4 invoices
-- -----------------------------------------------------------------------------
CREATE TABLE invoices (
    id              UUID          NOT NULL DEFAULT gen_random_uuid(),
    tenant_id       UUID          NOT NULL,
    subscription_id UUID          NOT NULL,
    invoice_number  VARCHAR(40)   NOT NULL,
    period_start    DATE,
    period_end      DATE,
    currency        CHAR(3)       NOT NULL DEFAULT 'PKR',
    subtotal        NUMERIC(12,2) NOT NULL,
    tax_amount      NUMERIC(12,2) NOT NULL DEFAULT 0,
    discount_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
    total_amount    NUMERIC(12,2) GENERATED ALWAYS AS (subtotal + tax_amount - discount_amount) STORED,
    issue_date      DATE          NOT NULL DEFAULT CURRENT_DATE,
    due_date        DATE          NOT NULL,
    status          VARCHAR(20)   NOT NULL DEFAULT 'draft',
    paid_at         TIMESTAMPTZ,
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_invoices PRIMARY KEY (id),
    CONSTRAINT uq_invoices_number UNIQUE (invoice_number),
    CONSTRAINT fk_invoices_tenant FOREIGN KEY (tenant_id)
        REFERENCES schools (id) ON DELETE RESTRICT,
    -- composite FK guarantees invoice.tenant_id = subscription.tenant_id
    CONSTRAINT fk_invoices_subscription FOREIGN KEY (subscription_id, tenant_id)
        REFERENCES subscriptions (id, tenant_id) ON DELETE RESTRICT,
    CONSTRAINT ck_invoices_amounts CHECK (subtotal >= 0 AND tax_amount >= 0 AND discount_amount >= 0
        AND discount_amount <= subtotal + tax_amount),
    CONSTRAINT ck_invoices_status CHECK (status IN ('draft','issued','partially_paid','paid','overdue','void','refunded')),
    CONSTRAINT ck_invoices_dates CHECK (due_date >= issue_date AND (period_end IS NULL OR period_start IS NULL OR period_end >= period_start)),
    CONSTRAINT ck_invoices_currency CHECK (currency ~ '^[A-Z]{3}$')
);
CREATE INDEX ix_invoices_subscription ON invoices (subscription_id);
CREATE INDEX ix_invoices_tenant_status ON invoices (tenant_id, status, due_date);
COMMENT ON TABLE  invoices IS 'Platform invoices billed to schools. Amounts are a snapshot at issue time.';
COMMENT ON COLUMN invoices.total_amount IS 'Generated: subtotal + tax_amount - discount_amount.';

-- -----------------------------------------------------------------------------
-- 4.4a invoice_lines (NEW) - what the school is charged for: flat fee, or students x rate + teachers x rate
-- -----------------------------------------------------------------------------
CREATE TABLE invoice_lines (
    id          UUID          NOT NULL DEFAULT gen_random_uuid(),
    invoice_id  UUID          NOT NULL,
    line_type   VARCHAR(20)   NOT NULL,
    description VARCHAR(255)  NOT NULL,
    quantity    INTEGER       NOT NULL DEFAULT 1,
    unit_price  NUMERIC(10,2) NOT NULL,
    amount      NUMERIC(12,2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
    created_at  TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_invoice_lines PRIMARY KEY (id),
    CONSTRAINT fk_invoice_lines_invoice FOREIGN KEY (invoice_id)
        REFERENCES invoices (id) ON DELETE CASCADE,
    CONSTRAINT ck_invoice_lines_type CHECK (line_type IN ('flat_fee','students','teachers','minimum_fee_topup','other')),
    CONSTRAINT ck_invoice_lines_values CHECK (quantity >= 0 AND unit_price >= 0)
);
CREATE INDEX ix_invoice_lines_invoice ON invoice_lines (invoice_id);
-- one students line and one teachers line per invoice
CREATE UNIQUE INDEX uq_invoice_lines_seat_type ON invoice_lines (invoice_id, line_type)
    WHERE line_type IN ('flat_fee','students','teachers','minimum_fee_topup');
COMMENT ON TABLE  invoice_lines IS 'NEW. Lines of a platform invoice. Per-user plan example: 420 students x 50 + 28 teachers x 100 = PKR 23,800. invoices.subtotal is kept equal to the sum of lines by trigger; lines can change only while the invoice is draft.';
COMMENT ON COLUMN invoice_lines.quantity IS 'Billable students/teachers for the period (from school_usage per the subscription count_method), or 1 for a flat fee.';

-- -----------------------------------------------------------------------------
-- 4.5 payments
-- -----------------------------------------------------------------------------
CREATE TABLE payments (
    id                    UUID          NOT NULL DEFAULT gen_random_uuid(),
    invoice_id            UUID          NOT NULL,
    amount                NUMERIC(12,2) NOT NULL,
    currency              CHAR(3)       NOT NULL DEFAULT 'PKR',
    payment_method        VARCHAR(30)   NOT NULL,
    transaction_reference VARCHAR(100),
    provider_reference    VARCHAR(150),
    status                VARCHAR(20)   NOT NULL DEFAULT 'pending',
    paid_at               TIMESTAMPTZ,
    proof_file_path       TEXT,
    notes                 TEXT,
    recorded_by           UUID,
    verified_by           UUID,
    verified_at           TIMESTAMPTZ,
    created_at            TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_payments PRIMARY KEY (id),
    CONSTRAINT fk_payments_invoice FOREIGN KEY (invoice_id)
        REFERENCES invoices (id) ON DELETE RESTRICT,
    CONSTRAINT fk_payments_recorded_by FOREIGN KEY (recorded_by)
        REFERENCES admins (id) ON DELETE RESTRICT,
    CONSTRAINT fk_payments_verified_by FOREIGN KEY (verified_by)
        REFERENCES admins (id) ON DELETE RESTRICT,
    CONSTRAINT ck_payments_amount CHECK (amount > 0),
    CONSTRAINT ck_payments_method CHECK (payment_method IN ('bank_transfer','cash','cheque','jazzcash','easypaisa','card','other')),
    CONSTRAINT ck_payments_status CHECK (status IN ('pending','succeeded','failed','refunded','reversed')),
    CONSTRAINT ck_payments_paid CHECK (status <> 'succeeded' OR paid_at IS NOT NULL),
    -- manual entry: a payment is either typed in by staff or (future) created from a gateway callback
    CONSTRAINT ck_payments_source CHECK (recorded_by IS NOT NULL OR provider_reference IS NOT NULL),
    -- a received payment counts only after a platform user has verified it (bank slip / cash receipt)
    CONSTRAINT ck_payments_verified CHECK (status <> 'succeeded' OR (verified_by IS NOT NULL AND verified_at IS NOT NULL))
);
CREATE UNIQUE INDEX uq_payments_provider_ref ON payments (payment_method, provider_reference)
    WHERE provider_reference IS NOT NULL;
CREATE INDEX ix_payments_invoice ON payments (invoice_id);
CREATE INDEX ix_payments_unverified ON payments (created_at) WHERE status = 'pending';
COMMENT ON TABLE  payments IS 'Payments against platform invoices (1:N per invoice). Currently entered MANUALLY by platform staff for offline payments (bank transfer, cash, cheque, JazzCash/Easypaisa transfer). Corrections via refund/reversal status, never edits.';
COMMENT ON COLUMN payments.transaction_reference IS 'Bank/wallet transaction id or cheque number written on the slip.';
COMMENT ON COLUMN payments.provider_reference IS 'Payment-gateway reference. Unused while billing is manual (reserved for a future gateway).';
COMMENT ON COLUMN payments.proof_file_path IS 'NEW. Uploaded bank slip / receipt image in private object storage.';
COMMENT ON COLUMN payments.recorded_by IS 'NEW. Platform user who entered the payment.';
COMMENT ON COLUMN payments.verified_by IS 'NEW. Platform user who confirmed the money was received (may differ from recorded_by for segregation of duties).';

-- -----------------------------------------------------------------------------
-- 4.6 settings
-- -----------------------------------------------------------------------------
CREATE TABLE settings (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    setting_key   VARCHAR(100) NOT NULL,
    setting_value TEXT,
    value_type    VARCHAR(10)  NOT NULL DEFAULT 'string',
    description   TEXT,
    updated_by    UUID,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_settings PRIMARY KEY (id),
    CONSTRAINT uq_settings_key UNIQUE (setting_key),
    CONSTRAINT fk_settings_updated_by FOREIGN KEY (updated_by)
        REFERENCES admins (id) ON DELETE SET NULL,
    CONSTRAINT ck_settings_type CHECK (value_type IN ('string','integer','decimal','boolean','json'))
);
COMMENT ON TABLE settings IS 'Global key/value configuration. Secrets are NOT stored here (use integrations + secrets manager).';

-- -----------------------------------------------------------------------------
-- 4.6 notifications
-- -----------------------------------------------------------------------------
CREATE TABLE notifications (
    id           UUID         NOT NULL DEFAULT gen_random_uuid(),
    recipient_id UUID         NOT NULL,
    title        VARCHAR(200) NOT NULL,
    message      TEXT         NOT NULL,
    channel      VARCHAR(10)  NOT NULL DEFAULT 'in_app',
    status       VARCHAR(20)  NOT NULL DEFAULT 'pending',
    sent_at      TIMESTAMPTZ,
    read_at      TIMESTAMPTZ,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_notifications PRIMARY KEY (id),
    CONSTRAINT fk_notifications_recipient FOREIGN KEY (recipient_id)
        REFERENCES admins (id) ON DELETE CASCADE,
    CONSTRAINT ck_notifications_channel CHECK (channel IN ('in_app','email','sms','push')),
    CONSTRAINT ck_notifications_status CHECK (status IN ('pending','sent','failed','read'))
);
CREATE INDEX ix_notifications_recipient ON notifications (recipient_id, created_at DESC);
COMMENT ON TABLE notifications IS 'Notifications to platform staff (not to school users; those live in the school schema).';

-- -----------------------------------------------------------------------------
-- 4.6 announcements
-- -----------------------------------------------------------------------------
CREATE TABLE announcements (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    title         VARCHAR(200) NOT NULL,
    content       TEXT         NOT NULL,
    target_type   VARCHAR(20)  NOT NULL DEFAULT 'all_tenants',
    target_filter JSONB        NOT NULL DEFAULT '{}'::jsonb,
    publish_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    expires_at    TIMESTAMPTZ,
    status        VARCHAR(20)  NOT NULL DEFAULT 'draft',
    created_by    UUID,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_announcements PRIMARY KEY (id),
    CONSTRAINT fk_announcements_created_by FOREIGN KEY (created_by)
        REFERENCES admins (id) ON DELETE SET NULL,
    CONSTRAINT ck_announcements_target CHECK (target_type IN ('all_tenants','plan','schools','platform_staff')),
    CONSTRAINT ck_announcements_status CHECK (status IN ('draft','scheduled','published','archived')),
    CONSTRAINT ck_announcements_dates CHECK (expires_at IS NULL OR expires_at > publish_at)
);
CREATE INDEX ix_announcements_publish ON announcements (status, publish_at);
COMMENT ON TABLE  announcements IS 'Platform-wide announcements shown to school admins (maintenance, releases).';
COMMENT ON COLUMN announcements.target_filter IS 'e.g. {"plan_ids":[...]} or {"tenant_ids":[...]} depending on target_type.';

-- -----------------------------------------------------------------------------
-- 4.6 tickets
-- -----------------------------------------------------------------------------
CREATE TABLE tickets (
    id                      UUID         NOT NULL DEFAULT gen_random_uuid(),
    ticket_number           VARCHAR(30)  NOT NULL,
    tenant_id               UUID         NOT NULL,
    opened_by_tenant_user_id UUID,
    opened_by_name          VARCHAR(150),
    opened_by_email         VARCHAR(255),
    subject                 VARCHAR(255) NOT NULL,
    description             TEXT         NOT NULL,
    category                VARCHAR(30),
    priority                VARCHAR(10)  NOT NULL DEFAULT 'medium',
    status                  VARCHAR(20)  NOT NULL DEFAULT 'open',
    assigned_to             UUID,
    resolved_at             TIMESTAMPTZ,
    closed_at               TIMESTAMPTZ,
    created_at              TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at              TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_tickets PRIMARY KEY (id),
    CONSTRAINT uq_tickets_number UNIQUE (ticket_number),
    CONSTRAINT fk_tickets_tenant FOREIGN KEY (tenant_id)
        REFERENCES schools (id) ON DELETE RESTRICT,
    CONSTRAINT fk_tickets_assigned_to FOREIGN KEY (assigned_to)
        REFERENCES admins (id) ON DELETE SET NULL,
    CONSTRAINT ck_tickets_priority CHECK (priority IN ('low','medium','high','urgent')),
    CONSTRAINT ck_tickets_status CHECK (status IN ('open','in_progress','waiting_on_customer','resolved','closed'))
);
CREATE INDEX ix_tickets_tenant ON tickets (tenant_id, status);
CREATE INDEX ix_tickets_assignee ON tickets (assigned_to, status) WHERE status NOT IN ('resolved','closed');
COMMENT ON TABLE  tickets IS 'Support requests raised by schools, including subscription requests (category = subscription) while billing is manual.';

-- subscriptions.request_ticket_id -> tickets (added here because tickets is created after subscriptions)
ALTER TABLE subscriptions
    ADD CONSTRAINT fk_subscriptions_request_ticket FOREIGN KEY (request_ticket_id)
        REFERENCES tickets (id) ON DELETE SET NULL;
COMMENT ON COLUMN tickets.opened_by_tenant_user_id IS 'Logical reference to users.id in the school''s schema (no cross-database FK). Name/e-mail snapshotted alongside.';

-- -----------------------------------------------------------------------------
-- 4.6 ticket_messages
-- -----------------------------------------------------------------------------
CREATE TABLE ticket_messages (
    id                    UUID        NOT NULL DEFAULT gen_random_uuid(),
    ticket_id             UUID        NOT NULL,
    sender_type           VARCHAR(20) NOT NULL,
    sender_id             UUID,
    sender_tenant_user_id UUID,
    message               TEXT        NOT NULL,
    attachment_path       TEXT,
    is_internal_note      BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_ticket_messages PRIMARY KEY (id),
    CONSTRAINT fk_ticket_messages_ticket FOREIGN KEY (ticket_id)
        REFERENCES tickets (id) ON DELETE CASCADE,
    CONSTRAINT fk_ticket_messages_sender FOREIGN KEY (sender_id)
        REFERENCES admins (id) ON DELETE SET NULL,
    CONSTRAINT ck_ticket_messages_sender_type CHECK (sender_type IN ('platform_user','tenant_user','system')),
    CONSTRAINT ck_ticket_messages_sender CHECK (
        (sender_type = 'tenant_user' AND sender_id IS NULL)
        OR (sender_type = 'platform_user' AND sender_tenant_user_id IS NULL)
        OR (sender_type = 'system' AND sender_id IS NULL AND sender_tenant_user_id IS NULL)),
    CONSTRAINT ck_ticket_messages_internal CHECK (NOT is_internal_note OR sender_type = 'platform_user')
);
CREATE INDEX ix_ticket_messages_ticket ON ticket_messages (ticket_id, created_at);
COMMENT ON TABLE  ticket_messages IS 'Conversation on a ticket. Sender is a platform user (FK) or a tenant user (logical id only).';

-- -----------------------------------------------------------------------------
-- 4.6 audit_logs   (MERGED with 3.12 tenant_audit_logs)
-- -----------------------------------------------------------------------------
CREATE TABLE audit_logs (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    tenant_id   UUID,
    actor_id    UUID,
    action      VARCHAR(100) NOT NULL,
    entity_type VARCHAR(100) NOT NULL,
    entity_id   UUID,
    old_values  JSONB,
    new_values  JSONB,
    metadata    JSONB        NOT NULL DEFAULT '{}'::jsonb,
    ip_address  INET,
    user_agent  TEXT,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_audit_logs PRIMARY KEY (id),
    CONSTRAINT fk_audit_logs_tenant FOREIGN KEY (tenant_id)
        REFERENCES schools (id) ON DELETE RESTRICT,
    CONSTRAINT fk_audit_logs_actor FOREIGN KEY (actor_id)
        REFERENCES admins (id) ON DELETE RESTRICT
);
CREATE INDEX ix_audit_logs_tenant ON audit_logs (tenant_id, created_at DESC) WHERE tenant_id IS NOT NULL;
CREATE INDEX ix_audit_logs_actor ON audit_logs (actor_id, created_at DESC);
CREATE INDEX ix_audit_logs_entity ON audit_logs (entity_type, entity_id);
COMMENT ON TABLE  audit_logs IS 'Append-only audit trail of platform actions. tenant_id set = tenant administration (former tenant_audit_logs, exposed via the tenant_audit_logs view). Updates/deletes blocked by trigger.';
COMMENT ON COLUMN audit_logs.actor_id IS 'NULL = system/automated action.';

-- -----------------------------------------------------------------------------
-- 4.6 webhooks
-- -----------------------------------------------------------------------------
CREATE TABLE webhooks (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    provider      VARCHAR(50)  NOT NULL,
    event_id      VARCHAR(150) NOT NULL,
    event_type    VARCHAR(100),
    payload       JSONB        NOT NULL,
    signature_valid BOOLEAN,
    status        VARCHAR(20)  NOT NULL DEFAULT 'received',
    error_message TEXT,
    received_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    processed_at  TIMESTAMPTZ,
    CONSTRAINT pk_webhooks PRIMARY KEY (id),
    CONSTRAINT uq_webhooks UNIQUE (provider, event_id),
    CONSTRAINT ck_webhooks_status CHECK (status IN ('received','processing','processed','failed','ignored'))
);
CREATE INDEX ix_webhooks_pending ON webhooks (status, received_at) WHERE status IN ('received','failed');
COMMENT ON TABLE webhooks IS 'Inbound webhooks (payment gateways etc.). UNIQUE(provider,event_id) gives idempotent processing.';

-- -----------------------------------------------------------------------------
-- 4.6 integrations
-- -----------------------------------------------------------------------------
CREATE TABLE integrations (
    id                         UUID         NOT NULL DEFAULT gen_random_uuid(),
    provider                   VARCHAR(50)  NOT NULL,
    integration_type           VARCHAR(30)  NOT NULL,
    configuration              JSONB        NOT NULL DEFAULT '{}'::jsonb,
    configuration_secret_ref   VARCHAR(255),
    status                     VARCHAR(20)  NOT NULL DEFAULT 'inactive',
    created_at                 TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at                 TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_integrations PRIMARY KEY (id),
    CONSTRAINT uq_integrations UNIQUE (provider, integration_type),
    CONSTRAINT ck_integrations_type CHECK (integration_type IN ('payment','email','sms','whatsapp','push','storage','dns','monitoring','other')),
    CONSTRAINT ck_integrations_status CHECK (status IN ('active','inactive','error'))
);
COMMENT ON COLUMN integrations.configuration IS 'Non-secret settings only (endpoints, sender ids).';
COMMENT ON COLUMN integrations.configuration_secret_ref IS 'Secrets-manager reference (was configuration_secret). API keys are never stored in the DB.';

-- -----------------------------------------------------------------------------
-- 4.6 admin_logins
-- -----------------------------------------------------------------------------
CREATE TABLE admin_logins (
    id              UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id         UUID,
    attempted_email VARCHAR(255),
    ip_address      INET,
    user_agent      TEXT,
    status          VARCHAR(20)  NOT NULL,
    failure_reason  VARCHAR(100),
    logged_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_admin_logins PRIMARY KEY (id),
    CONSTRAINT fk_admin_logins_user FOREIGN KEY (user_id)
        REFERENCES admins (id) ON DELETE SET NULL,
    CONSTRAINT ck_admin_logins_status CHECK (status IN ('success','failed','locked','two_factor_required','two_factor_failed'))
);
CREATE INDEX ix_admin_logins_user ON admin_logins (user_id, logged_at DESC);
CREATE INDEX ix_admin_logins_ip ON admin_logins (ip_address, logged_at DESC);
COMMENT ON TABLE admin_logins IS 'Login attempts of platform staff; user_id NULL when the e-mail did not match an account.';


-- =============================================================================
-- PART 2 - FUNCTIONS, TRIGGERS, VIEWS
-- =============================================================================

CREATE OR REPLACE FUNCTION set_updated_at() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END;
$$;
COMMENT ON FUNCTION set_updated_at() IS 'Keeps updated_at current on every UPDATE.';

-- attach set_updated_at to every table that has an updated_at column
DO $$
DECLARE r record;
BEGIN
    FOR r IN SELECT c.table_name FROM information_schema.columns c
             JOIN information_schema.tables t ON t.table_schema = c.table_schema AND t.table_name = c.table_name
             WHERE c.table_schema = current_schema() AND c.column_name = 'updated_at' AND t.table_type = 'BASE TABLE'
    LOOP
        EXECUTE format('CREATE TRIGGER trg_%s_updated_at BEFORE UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION set_updated_at()',
                       r.table_name, r.table_name);
    END LOOP;
END;
$$;

-- audit logs are append-only
CREATE OR REPLACE FUNCTION prevent_modification() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% is append-only; % is not allowed', TG_TABLE_NAME, TG_OP
        USING ERRCODE = 'insufficient_privilege';
END;
$$;
CREATE TRIGGER trg_audit_logs_append_only
    BEFORE UPDATE OR DELETE ON audit_logs
    FOR EACH ROW EXECUTE FUNCTION prevent_modification();

-- succeeded payments may only change status (to refunded/reversed); amounts are immutable
CREATE OR REPLACE FUNCTION protect_subscription_payment() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.status = 'succeeded' AND (
         NEW.amount IS DISTINCT FROM OLD.amount OR NEW.invoice_id IS DISTINCT FROM OLD.invoice_id
      OR NEW.currency IS DISTINCT FROM OLD.currency OR NEW.paid_at IS DISTINCT FROM OLD.paid_at
      OR NEW.verified_by IS DISTINCT FROM OLD.verified_by OR NEW.verified_at IS DISTINCT FROM OLD.verified_at
      OR NEW.status NOT IN ('succeeded','refunded','reversed')) THEN
        RAISE EXCEPTION 'Succeeded payment % cannot be modified; record a refund/reversal instead', OLD.id;
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_payments_protect
    BEFORE UPDATE ON payments
    FOR EACH ROW EXECUTE FUNCTION protect_subscription_payment();

-- Compatibility view: the original tenant_audit_logs table (3.12) is merged into audit_logs
CREATE VIEW tenant_audit_logs AS
SELECT id, tenant_id, actor_id, action, entity_type, entity_id, old_values, new_values, ip_address, created_at
FROM audit_logs
WHERE tenant_id IS NOT NULL;
COMMENT ON VIEW tenant_audit_logs IS 'Compatibility view of the original 3.12 tenant_audit_logs (tenant-scoped rows of audit_logs).';

-- Current subscription per tenant (replaces schools.subscription_id)
-- Copy agreed prices from the plan when a subscription is created without them
CREATE OR REPLACE FUNCTION fill_subscription_pricing() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE p plans%ROWTYPE;
BEGIN
    SELECT * INTO p FROM plans WHERE id = NEW.plan_id;
    NEW.pricing_model       := COALESCE(NEW.pricing_model, p.pricing_model);
    NEW.monthly_price       := COALESCE(NEW.monthly_price, p.monthly_price);
    NEW.yearly_price        := COALESCE(NEW.yearly_price, p.yearly_price);
    NEW.minimum_monthly_fee := COALESCE(NEW.minimum_monthly_fee, p.minimum_monthly_fee);
    NEW.count_method        := COALESCE(NEW.count_method, p.count_method);
    IF NEW.pricing_model = 'per_user' THEN
        NEW.price_per_student := COALESCE(NEW.price_per_student, p.price_per_student);
        NEW.price_per_teacher := COALESCE(NEW.price_per_teacher, p.price_per_teacher);
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_subscriptions_fill_pricing
    BEFORE INSERT ON subscriptions
    FOR EACH ROW EXECUTE FUNCTION fill_subscription_pricing();

-- invoices.subtotal = sum of its lines; lines are editable only while the invoice is a draft
CREATE OR REPLACE FUNCTION on_invoice_line_change() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_invoice UUID := COALESCE(NEW.invoice_id, OLD.invoice_id);
        v_status  VARCHAR(20);
BEGIN
    SELECT status INTO v_status FROM invoices WHERE id = v_invoice;
    IF v_status IS NOT NULL AND v_status <> 'draft' THEN
        RAISE EXCEPTION 'Invoice % is %; lines can only change while it is draft', v_invoice, v_status;
    END IF;
    IF TG_OP = 'UPDATE' AND NEW.invoice_id <> OLD.invoice_id THEN
        RAISE EXCEPTION 'An invoice line cannot be moved to another invoice';
    END IF;
    UPDATE invoices SET subtotal = (SELECT COALESCE(sum(amount), 0) FROM invoice_lines WHERE invoice_id = v_invoice)
    WHERE id = v_invoice;
    RETURN NULL;
END $$;
CREATE TRIGGER trg_invoice_lines_recalc
    AFTER INSERT OR UPDATE OR DELETE ON invoice_lines
    FOR EACH ROW EXECUTE FUNCTION on_invoice_line_change();

-- Expected charge for the current calendar month of every live subscription, from daily usage snapshots
-- (school_usage metric_key = 'billable_students' / 'billable_teachers', written by the daily usage job)
CREATE VIEW billing_preview AS
WITH m AS (
    SELECT u.tenant_id, u.metric_key, max(u.metric_value) AS peak_value,
           (array_agg(u.metric_value ORDER BY u.recorded_at DESC))[1] AS latest_value
    FROM school_usage u
    WHERE u.metric_key IN ('billable_students','billable_teachers')
      AND u.recorded_at >= date_trunc('month', now())
    GROUP BY u.tenant_id, u.metric_key
), c AS (
    SELECT s.id AS subscription_id, s.tenant_id, s.pricing_model, s.count_method, s.monthly_price,
           s.price_per_student, s.price_per_teacher, s.minimum_monthly_fee,
           COALESCE((SELECT CASE WHEN s.count_method = 'peak' THEN peak_value ELSE latest_value END
                     FROM m WHERE m.tenant_id = s.tenant_id AND m.metric_key = 'billable_students'), 0) AS students,
           COALESCE((SELECT CASE WHEN s.count_method = 'peak' THEN peak_value ELSE latest_value END
                     FROM m WHERE m.tenant_id = s.tenant_id AND m.metric_key = 'billable_teachers'), 0) AS teachers
    FROM subscriptions s
    WHERE s.status IN ('active','past_due','grace_period')
)
SELECT c.subscription_id, c.tenant_id, t.school_name, c.pricing_model, c.count_method,
       c.students, c.price_per_student, c.teachers, c.price_per_teacher,
       CASE WHEN c.pricing_model = 'flat' THEN c.monthly_price
            ELSE GREATEST(c.students * c.price_per_student + c.teachers * c.price_per_teacher, c.minimum_monthly_fee)
       END AS expected_monthly_amount
FROM c JOIN schools t ON t.id = c.tenant_id;
COMMENT ON VIEW billing_preview IS 'Expected charge this month per live subscription: flat price, or students x rate + teachers x rate (not below minimum_monthly_fee). Used to prepare the monthly invoice.';

CREATE VIEW current_subscriptions AS
SELECT s.tenant_id, s.id AS subscription_id, s.plan_id, p.slug AS plan_slug, s.billing_cycle,
       s.status, s.start_date, s.end_date, s.trial_ends_at, s.grace_period_ends_at, s.auto_renew
FROM subscriptions s
JOIN plans p ON p.id = s.plan_id
WHERE s.status IN ('trialing','active','past_due','grace_period');
COMMENT ON VIEW current_subscriptions IS 'Live subscription for each tenant (at most one, enforced by uq_subscriptions_one_live).';

-- Manual billing worklist: subscriptions waiting for payment confirmation / activation
CREATE VIEW pending_activations AS
SELECT s.id AS subscription_id, s.tenant_id, t.school_name, t.tenant_code, p.name AS plan_name,
       s.billing_cycle, s.start_date, s.end_date, s.request_ticket_id, s.created_at AS requested_at,
       COALESCE(inv.invoiced, 0)          AS invoiced_amount,
       COALESCE(pay.verified_paid, 0)     AS verified_paid_amount,
       COALESCE(pay.unverified_count, 0)  AS payments_awaiting_verification
FROM subscriptions s
JOIN schools t            ON t.id = s.tenant_id
JOIN plans p ON p.id = s.plan_id
LEFT JOIN LATERAL (SELECT sum(i.total_amount) AS invoiced FROM invoices i
                   WHERE i.subscription_id = s.id AND i.status NOT IN ('void','draft')) inv ON TRUE
LEFT JOIN LATERAL (SELECT sum(sp.amount) FILTER (WHERE sp.status = 'succeeded') AS verified_paid,
                          count(*) FILTER (WHERE sp.status = 'pending')         AS unverified_count
                   FROM payments sp JOIN invoices i ON i.id = sp.invoice_id
                   WHERE i.subscription_id = s.id) pay ON TRUE
WHERE s.status = 'pending';
COMMENT ON VIEW pending_activations IS 'Platform-admin worklist while billing is manual: requested subscriptions with invoiced vs verified-paid amounts.';

-- Request routing: hostname -> tenant -> database location (no secrets)
CREATE VIEW school_lookup AS
SELECT d.domain, d.is_primary, t.id AS tenant_id, t.slug, t.status AS tenant_status,
       db.database_host, db.database_port, db.database_name,
       sc.schema_name, sc.db_role, sc.credentials_secret_ref,
       sc.schema_version, sc.status AS schema_status
FROM school_domains d
JOIN schools t           ON t.id = d.tenant_id AND t.deleted_at IS NULL
JOIN school_schemas sc   ON sc.tenant_id = t.id
JOIN shared_databases db ON db.id = sc.shared_database_id
WHERE d.is_active AND d.verification_status = 'verified';
COMMENT ON VIEW school_lookup IS 'Lookup used by the tenant resolver middleware: host name -> database + schema + role. Grant SELECT to the router role only.';

-- Capacity of each shared database, used by the provisioning job to place a new school
CREATE VIEW database_capacity AS
SELECT db.id AS shared_database_id, db.database_host, db.database_port, db.database_name, db.status,
       db.max_schools,
       count(sc.id) FILTER (WHERE sc.status NOT IN ('dropped'))                       AS schools,
       db.max_schools - count(sc.id) FILTER (WHERE sc.status NOT IN ('dropped'))      AS free_slots
FROM shared_databases db
LEFT JOIN school_schemas sc ON sc.shared_database_id = db.id
GROUP BY db.id;
COMMENT ON VIEW database_capacity IS 'Schools per shared database and free slots. New school -> the active database with the most free_slots; none left -> create a new shared database.';

-- End of master_schema.sql
