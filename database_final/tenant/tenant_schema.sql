-- =============================================================================
-- ModernSMS - TENANT (SCHOOL) DATABASE SCHEMA TEMPLATE
-- File:     tenant_schema.sql
-- Engine:   PostgreSQL 15 or later (uses NULLS NOT DISTINCT, gen_random_uuid())
-- Model:    SCHEMA-PER-SCHOOL. This file is executed once per school into a
--           new, EMPTY schema (school_<code>) inside a shared database:
--               CREATE SCHEMA school_bf001 AUTHORIZATION sms_bf001_owner;
--               SET search_path = school_bf001;
--               \i tenant_schema.sql
--           Every row in the schema belongs to exactly one school, so there is
--           deliberately NO school_id column: each school has its own tables and
--           its own login role that has no privileges on other schools' schemas,
--           and every UNIQUE constraint is already "per school".
--           The master database knows this schema through school_schemas;
--           nothing here references the master DB with a foreign key.
--           All names below are unqualified and resolve to the target schema.
--
-- Conventions
--   * snake_case, plural table names, UUID primary keys named "id".
--   * Enumerations are VARCHAR + CHECK (migratable in a transaction).
--   * Spec "status BOOLEAN" columns are renamed is_active BOOLEAN for clarity.
--   * TIMESTAMPTZ everywhere; money NUMERIC(12,2) in the school currency
--     (school.currency).
--   * Foreign keys: ON DELETE RESTRICT for business references, CASCADE for
--     owned child rows (items, details, junction rows), SET NULL for optional
--     references. UUID keys are immutable, so ON UPDATE is NO ACTION.
--   * Actor columns (*_by) reference users(id). Users are soft-deleted
--     (deleted_at), never hard-deleted, so history stays intact.
--   * Denormalised parent keys (e.g. enrollment.class_id next to section_id)
--     are protected by COMPOSITE foreign keys so they can never disagree.
--
-- Layout
--   PART 1  Tables, keys, constraints, indexes, comments  (pure DDL, ERD-safe)
--   PART 2  Functions, triggers, views                    (PL/pgSQL)
--   PART 3  Pin functions to this school's schema, schema version stamp
-- =============================================================================

SET client_min_messages = warning;

-- Safety: refuse to install into the shared "public" schema
DO $$
BEGIN
    IF current_schema() IS NULL OR current_schema() = 'public' THEN
        RAISE EXCEPTION 'Run tenant_schema.sql inside a school schema: CREATE SCHEMA school_<code>; SET search_path = school_<code>;';
    END IF;
END $$;

-- =============================================================================
-- PART 1 - TABLES
-- =============================================================================

-- ############################################################################
-- 21 + 0. SCHEMA VERSIONING
-- ############################################################################
CREATE TABLE migrations (
    version     VARCHAR(30)  NOT NULL,
    description VARCHAR(255) NOT NULL,
    checksum    VARCHAR(128),
    applied_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_migrations PRIMARY KEY (version)
);
COMMENT ON TABLE migrations IS 'NEW. Migrations applied to this school schema. Latest version is mirrored in master.school_schemas.schema_version.';

-- ############################################################################
-- 6. USERS (identity first - almost every table references users)
-- ############################################################################

-- 6.1 users
CREATE TABLE users (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    name                VARCHAR(150) NOT NULL,
    email               VARCHAR(255),
    phone               VARCHAR(20)  NOT NULL,
    username            VARCHAR(50),
    password_hash       VARCHAR(255),
    profile_photo       TEXT,
    status              VARCHAR(20)  NOT NULL DEFAULT 'pending',
    two_factor_enabled  BOOLEAN      NOT NULL DEFAULT FALSE,
    failed_login_count  SMALLINT     NOT NULL DEFAULT 0,
    locked_until        TIMESTAMPTZ,
    email_verified_at   TIMESTAMPTZ,
    phone_verified_at   TIMESTAMPTZ,
    last_login_at       TIMESTAMPTZ,
    password_changed_at TIMESTAMPTZ,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    deleted_at          TIMESTAMPTZ,
    CONSTRAINT pk_users PRIMARY KEY (id),
    CONSTRAINT ck_users_status CHECK (status IN ('active','inactive','suspended','pending')),
    CONSTRAINT ck_users_email_lower CHECK (email IS NULL OR email = lower(email)),
    CONSTRAINT ck_users_username_lower CHECK (username IS NULL OR username = lower(username)),
    CONSTRAINT ck_users_phone CHECK (phone ~ '^\+?[0-9]{7,15}$'),
    CONSTRAINT ck_users_password CHECK (password_hash IS NOT NULL OR status = 'pending'),
    CONSTRAINT ck_users_failed_login CHECK (failed_login_count >= 0)
);
CREATE UNIQUE INDEX uq_users_email ON users (email) WHERE email IS NOT NULL AND deleted_at IS NULL;
CREATE UNIQUE INDEX uq_users_phone ON users (phone) WHERE deleted_at IS NULL;
CREATE UNIQUE INDEX uq_users_username ON users (username) WHERE username IS NOT NULL AND deleted_at IS NULL;
COMMENT ON TABLE  users IS 'Every login identity of this school: staff, teachers and parents. Students do not log in.';
COMMENT ON COLUMN users.phone IS 'Normalised digits (E.164 recommended, e.g. +923001234567). Unique among non-deleted users; primary login for parents.';
COMMENT ON COLUMN users.password_hash IS 'Argon2id/bcrypt hash from the application. NULL only while status = pending (invited, OTP login not yet completed).';

-- 21.2 files (generic file store, needed early by school.logo_file_id)
CREATE TABLE files (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    uploaded_by   UUID,
    entity_type   VARCHAR(60)  NOT NULL,
    entity_id     UUID,
    original_name VARCHAR(255) NOT NULL,
    storage_path  TEXT         NOT NULL,
    mime_type     VARCHAR(100) NOT NULL,
    file_size     BIGINT       NOT NULL,
    checksum      VARCHAR(128),
    visibility    VARCHAR(20)  NOT NULL DEFAULT 'private',
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    deleted_at    TIMESTAMPTZ,
    CONSTRAINT pk_files PRIMARY KEY (id),
    CONSTRAINT fk_files_uploaded_by FOREIGN KEY (uploaded_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_files_size CHECK (file_size >= 0),
    CONSTRAINT ck_files_visibility CHECK (visibility IN ('private','internal','parents','public'))
);
CREATE INDEX ix_files_entity ON files (entity_type, entity_id);
COMMENT ON TABLE  files IS 'Metadata of every uploaded file (object storage). Polymorphic link via entity_type/entity_id.';
COMMENT ON COLUMN files.storage_path IS 'Object key in the tenant''s private bucket/prefix; served through signed URLs only.';

-- ############################################################################
-- 5. SCHOOL PROFILE, BRANDING, SETTINGS, BRANCHES
-- ############################################################################

-- 5.1 school (singleton)
CREATE TABLE school (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    singleton           BOOLEAN      NOT NULL DEFAULT TRUE,
    school_name         VARCHAR(200) NOT NULL,
    short_name          VARCHAR(50),
    registration_number VARCHAR(50),
    school_code         VARCHAR(30)  NOT NULL,
    email               VARCHAR(255) NOT NULL,
    phone               VARCHAR(20)  NOT NULL,
    alternate_phone     VARCHAR(20),
    website             VARCHAR(255),
    address             TEXT         NOT NULL,
    province            VARCHAR(50)  NOT NULL,
    district            VARCHAR(80)  NOT NULL,
    city                VARCHAR(80)  NOT NULL,
    postal_code         VARCHAR(10),
    country             VARCHAR(60)  NOT NULL DEFAULT 'Pakistan',
    timezone            VARCHAR(50)  NOT NULL DEFAULT 'Asia/Karachi',
    currency            CHAR(3)      NOT NULL DEFAULT 'PKR',
    logo_file_id        UUID,
    established_date    DATE,
    status              VARCHAR(20)  NOT NULL DEFAULT 'active',
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_school PRIMARY KEY (id),
    CONSTRAINT uq_school_singleton UNIQUE (singleton),
    CONSTRAINT uq_school_code UNIQUE (school_code),
    CONSTRAINT fk_school_logo FOREIGN KEY (logo_file_id) REFERENCES files (id) ON DELETE SET NULL,
    CONSTRAINT ck_school_singleton CHECK (singleton),
    CONSTRAINT ck_school_status CHECK (status IN ('active','inactive','suspended')),
    CONSTRAINT ck_school_currency CHECK (currency ~ '^[A-Z]{3}$')
);
COMMENT ON TABLE  school IS 'Official identity of THIS school. Exactly one row (singleton column + unique).';
COMMENT ON COLUMN school.school_code IS 'Should equal master.schools.tenant_code (kept in sync by provisioning, no cross-DB FK).';

-- 5.2 branding (singleton)
CREATE TABLE branding (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    singleton           BOOLEAN      NOT NULL DEFAULT TRUE,
    school_name_display VARCHAR(200) NOT NULL,
    logo_light          TEXT,
    logo_dark           TEXT,
    favicon             TEXT,
    primary_color       VARCHAR(9)   NOT NULL DEFAULT '#1E40AF',
    secondary_color     VARCHAR(9),
    accent_color        VARCHAR(9),
    background_color    VARCHAR(9),
    text_color          VARCHAR(9),
    font_family         VARCHAR(100),
    theme_mode          VARCHAR(10)  NOT NULL DEFAULT 'system',
    login_background    TEXT,
    dashboard_banner    TEXT,
    custom_css          TEXT,
    updated_by          UUID,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_branding PRIMARY KEY (id),
    CONSTRAINT uq_branding_singleton UNIQUE (singleton),
    CONSTRAINT fk_branding_updated_by FOREIGN KEY (updated_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_branding_singleton CHECK (singleton),
    CONSTRAINT ck_branding_theme CHECK (theme_mode IN ('light','dark','system')),
    CONSTRAINT ck_branding_colors CHECK (
        primary_color ~ '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$'
        AND (secondary_color  IS NULL OR secondary_color  ~ '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$')
        AND (accent_color     IS NULL OR accent_color     ~ '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$')
        AND (background_color IS NULL OR background_color ~ '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$')
        AND (text_color       IS NULL OR text_color       ~ '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$'))
);
COMMENT ON TABLE  branding IS 'Look & feel of dashboard and apps. One row per school (1:1 with school).';
COMMENT ON COLUMN branding.custom_css IS 'Must be sanitised by the application before rendering (XSS risk).';

-- 5.3 app_settings
CREATE TABLE app_settings (
    id                        UUID         NOT NULL DEFAULT gen_random_uuid(),
    app_type                  VARCHAR(10)  NOT NULL,
    app_display_name          VARCHAR(100) NOT NULL,
    app_logo                  TEXT,
    splash_screen_image       TEXT,
    welcome_message           TEXT,
    primary_color             VARCHAR(9),
    secondary_color           VARCHAR(9),
    support_email             VARCHAR(255),
    support_phone             VARCHAR(20),
    enable_push_notifications BOOLEAN      NOT NULL DEFAULT TRUE,
    enable_in_app_messaging   BOOLEAN      NOT NULL DEFAULT TRUE,
    configuration             JSONB        NOT NULL DEFAULT '{}'::jsonb,
    updated_by                UUID,
    created_at                TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at                TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_app_settings PRIMARY KEY (id),
    CONSTRAINT uq_app_settings_app UNIQUE (app_type),
    CONSTRAINT fk_app_settings_updated_by FOREIGN KEY (updated_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_app_settings_app CHECK (app_type IN ('admin','teacher','parent'))
);
COMMENT ON TABLE app_settings IS 'Per-application presentation settings (admin/teacher/parent). One row per app_type.';

-- 5.4 settings  (also absorbs 10.6 attendance_settings, category = 'attendance')
CREATE TABLE settings (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    setting_key   VARCHAR(100) NOT NULL,
    setting_value JSONB        NOT NULL,
    category      VARCHAR(50)  NOT NULL,
    description   TEXT,
    updated_by    UUID,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_settings PRIMARY KEY (id),
    CONSTRAINT uq_settings_key UNIQUE (setting_key),
    CONSTRAINT fk_settings_updated_by FOREIGN KEY (updated_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_settings_category CHECK (category IN (
        'general','attendance','admission','student','fees','exams','results','academic','calendar',
        'parent_app','teacher_app','notifications','payroll','library','transport','security'))
);
CREATE INDEX ix_settings_category ON settings (category);
COMMENT ON TABLE settings IS 'Key/value configuration (admission no. format, invoice numbering, attendance rules ...). attendance_settings is a view over category = attendance.';

-- 17.1 + 17.2 app_features  (MERGES parent_app_settings and teacher_app_settings)
CREATE TABLE app_features (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    app_type      VARCHAR(10)  NOT NULL,
    feature_key   VARCHAR(100) NOT NULL,
    is_enabled    BOOLEAN      NOT NULL DEFAULT TRUE,
    configuration JSONB        NOT NULL DEFAULT '{}'::jsonb,
    updated_by    UUID,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_app_features PRIMARY KEY (id),
    CONSTRAINT uq_app_features UNIQUE (app_type, feature_key),
    CONSTRAINT fk_app_features_updated_by FOREIGN KEY (updated_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_app_features_app CHECK (app_type IN ('parent','teacher'))
);
COMMENT ON TABLE app_features IS 'Feature toggles of the parent and teacher apps (view_results, pay_fees, mark_attendance ...). Views parent_app_settings / teacher_app_settings keep the original names.';

-- 5.5 branches  (branch_head_id FK added after employees exists)
CREATE TABLE branches (
    id             UUID         NOT NULL DEFAULT gen_random_uuid(),
    branch_name    VARCHAR(150) NOT NULL,
    branch_code    VARCHAR(20)  NOT NULL,
    address        TEXT         NOT NULL,
    city           VARCHAR(80)  NOT NULL,
    phone          VARCHAR(20),
    email          VARCHAR(255),
    branch_head_id UUID,
    is_main        BOOLEAN      NOT NULL DEFAULT FALSE,
    status         VARCHAR(20)  NOT NULL DEFAULT 'active',
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    deleted_at     TIMESTAMPTZ,
    CONSTRAINT pk_branches PRIMARY KEY (id),
    CONSTRAINT uq_branches_code UNIQUE (branch_code),
    CONSTRAINT ck_branches_status CHECK (status IN ('active','inactive','closed'))
);
CREATE UNIQUE INDEX uq_branches_one_main ON branches (is_main) WHERE is_main;
COMMENT ON TABLE branches IS 'Campuses of the school (1:N). Single-campus schools have one branch with is_main = true.';

-- 5.6 departments
CREATE TABLE departments (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    branch_id   UUID,
    name        VARCHAR(100) NOT NULL,
    code        VARCHAR(20)  NOT NULL,
    description TEXT,
    is_active   BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_departments PRIMARY KEY (id),
    CONSTRAINT uq_departments_code UNIQUE NULLS NOT DISTINCT (branch_id, code),
    CONSTRAINT fk_departments_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT
);
COMMENT ON TABLE departments IS 'Departments (Science, Admin, Accounts...). branch_id NULL = school-wide department.';

-- ############################################################################
-- 6. ROLES, PERMISSIONS, ACCESS
-- ############################################################################

-- 6.2 roles
CREATE TABLE roles (
    id             UUID         NOT NULL DEFAULT gen_random_uuid(),
    name           VARCHAR(100) NOT NULL,
    slug           VARCHAR(100) NOT NULL,
    description    TEXT,
    is_system_role BOOLEAN      NOT NULL DEFAULT FALSE,
    is_editable    BOOLEAN      NOT NULL DEFAULT TRUE,
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE,
    created_by     UUID,
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_roles PRIMARY KEY (id),
    CONSTRAINT uq_roles_slug UNIQUE (slug),
    CONSTRAINT fk_roles_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_roles_slug CHECK (slug ~ '^[a-z0-9_-]+$')
);
COMMENT ON TABLE roles IS 'School roles: seeded system roles (school-owner, school-admin, principal, teacher, accountant, parent ...) plus custom roles.';

-- 6.3 permissions
CREATE TABLE permissions (
    id              UUID         NOT NULL DEFAULT gen_random_uuid(),
    module          VARCHAR(50)  NOT NULL,
    submodule       VARCHAR(50),
    permission_key  VARCHAR(100) NOT NULL,
    permission_name VARCHAR(150) NOT NULL,
    description     TEXT,
    is_sensitive    BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_permissions PRIMARY KEY (id),
    CONSTRAINT uq_permissions_key UNIQUE (permission_key),
    CONSTRAINT ck_permissions_key CHECK (permission_key ~ '^[a-z0-9_]+(\.[a-z0-9_]+)+$')
);
CREATE INDEX ix_permissions_module ON permissions (module, submodule);
COMMENT ON TABLE  permissions IS 'Atomic permissions (students.view, fees.refund, exams.publish ...). Seeded from code; identical keys in every tenant.';
COMMENT ON COLUMN permissions.is_sensitive IS 'NEW. Marks permissions guarding private data (students.medical.view, students.bform.view, payroll.view).';

-- 6.4 role_permissions
CREATE TABLE role_permissions (
    id            UUID        NOT NULL DEFAULT gen_random_uuid(),
    role_id       UUID        NOT NULL,
    permission_id UUID        NOT NULL,
    allowed       BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_role_permissions PRIMARY KEY (id),
    CONSTRAINT uq_role_permissions UNIQUE (role_id, permission_id),
    CONSTRAINT fk_role_permissions_role FOREIGN KEY (role_id) REFERENCES roles (id) ON DELETE CASCADE,
    CONSTRAINT fk_role_permissions_permission FOREIGN KEY (permission_id) REFERENCES permissions (id) ON DELETE CASCADE
);
CREATE INDEX ix_role_permissions_permission ON role_permissions (permission_id);
COMMENT ON TABLE role_permissions IS 'Junction roles <-> permissions (M:N).';

-- 6.5 user_roles
CREATE TABLE user_roles (
    id          UUID        NOT NULL DEFAULT gen_random_uuid(),
    user_id     UUID        NOT NULL,
    role_id     UUID        NOT NULL,
    branch_id   UUID,
    assigned_by UUID,
    valid_from  TIMESTAMPTZ NOT NULL DEFAULT now(),
    valid_until TIMESTAMPTZ,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_user_roles PRIMARY KEY (id),
    CONSTRAINT uq_user_roles UNIQUE NULLS NOT DISTINCT (user_id, role_id, branch_id),
    CONSTRAINT fk_user_roles_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT fk_user_roles_role FOREIGN KEY (role_id) REFERENCES roles (id) ON DELETE RESTRICT,
    CONSTRAINT fk_user_roles_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE CASCADE,
    CONSTRAINT fk_user_roles_assigned_by FOREIGN KEY (assigned_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_user_roles_validity CHECK (valid_until IS NULL OR valid_until > valid_from)
);
CREATE INDEX ix_user_roles_role ON user_roles (role_id);
CREATE INDEX ix_user_roles_branch ON user_roles (branch_id);
COMMENT ON TABLE user_roles IS 'Roles held by a user (M:N), optionally scoped to a branch and time window. branch_id NULL = all branches.';

-- 6.6 user_permissions
CREATE TABLE user_permissions (
    id            UUID        NOT NULL DEFAULT gen_random_uuid(),
    user_id       UUID        NOT NULL,
    permission_id UUID        NOT NULL,
    is_allowed    BOOLEAN     NOT NULL,
    branch_id     UUID,
    reason        TEXT,
    granted_by    UUID,
    expires_at    TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_user_permissions PRIMARY KEY (id),
    CONSTRAINT uq_user_permissions UNIQUE NULLS NOT DISTINCT (user_id, permission_id, branch_id),
    CONSTRAINT fk_user_permissions_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT fk_user_permissions_permission FOREIGN KEY (permission_id) REFERENCES permissions (id) ON DELETE CASCADE,
    CONSTRAINT fk_user_permissions_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE CASCADE,
    CONSTRAINT fk_user_permissions_granted_by FOREIGN KEY (granted_by) REFERENCES users (id) ON DELETE SET NULL
);
COMMENT ON TABLE user_permissions IS 'Per-user grant (is_allowed=true) or deny (false) on top of roles. Deny wins. Optional branch scope and expiry.';

-- 6.7 user_branches
CREATE TABLE user_branches (
    id           UUID        NOT NULL DEFAULT gen_random_uuid(),
    user_id      UUID        NOT NULL,
    branch_id    UUID        NOT NULL,
    access_level VARCHAR(10) NOT NULL DEFAULT 'full',
    is_default   BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_user_branches PRIMARY KEY (id),
    CONSTRAINT uq_user_branches UNIQUE (user_id, branch_id),
    CONSTRAINT fk_user_branches_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT fk_user_branches_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE CASCADE,
    CONSTRAINT ck_user_branches_level CHECK (access_level IN ('read','write','full'))
);
CREATE UNIQUE INDEX uq_user_branches_default ON user_branches (user_id) WHERE is_default;
CREATE INDEX ix_user_branches_branch ON user_branches (branch_id);
COMMENT ON TABLE user_branches IS 'Branches a user may work in; one default branch per user.';

-- 6.9 devices
CREATE TABLE devices (
    id                UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id           UUID         NOT NULL,
    device_identifier VARCHAR(255) NOT NULL,
    device_name       VARCHAR(150),
    device_type       VARCHAR(10)  NOT NULL,
    app_type          VARCHAR(10),
    push_token        TEXT,
    last_active_at    TIMESTAMPTZ,
    is_active         BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_devices PRIMARY KEY (id),
    CONSTRAINT uq_devices UNIQUE (user_id, device_identifier),
    CONSTRAINT fk_devices_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT ck_devices_type CHECK (device_type IN ('android','ios','web')),
    CONSTRAINT ck_devices_app CHECK (app_type IS NULL OR app_type IN ('admin','teacher','parent'))
);
COMMENT ON TABLE devices IS 'Registered devices and push tokens per user (1:N).';

-- 6.8 login_sessions
CREATE TABLE login_sessions (
    id                 UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id            UUID         NOT NULL,
    session_token_hash VARCHAR(128) NOT NULL,
    device_id          UUID,
    ip_address         INET,
    user_agent         TEXT,
    created_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    last_seen_at       TIMESTAMPTZ,
    expires_at         TIMESTAMPTZ  NOT NULL,
    revoked_at         TIMESTAMPTZ,
    CONSTRAINT pk_login_sessions PRIMARY KEY (id),
    CONSTRAINT uq_login_sessions_token UNIQUE (session_token_hash),
    CONSTRAINT fk_login_sessions_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT fk_login_sessions_device FOREIGN KEY (device_id) REFERENCES devices (id) ON DELETE SET NULL,
    CONSTRAINT ck_login_sessions_expiry CHECK (expires_at > created_at)
);
CREATE INDEX ix_login_sessions_user ON login_sessions (user_id, expires_at);
COMMENT ON TABLE login_sessions IS 'Login sessions / refresh tokens (hash only). revoked_at enables forced logout.';

-- NEW otp_codes
CREATE TABLE otp_codes (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id     UUID         NOT NULL,
    purpose     VARCHAR(30)  NOT NULL,
    channel     VARCHAR(10)  NOT NULL,
    token_hash  VARCHAR(128) NOT NULL,
    attempts    SMALLINT     NOT NULL DEFAULT 0,
    expires_at  TIMESTAMPTZ  NOT NULL,
    consumed_at TIMESTAMPTZ,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_otp_codes PRIMARY KEY (id),
    CONSTRAINT uq_otp_codes_hash UNIQUE (token_hash),
    CONSTRAINT fk_otp_codes_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT ck_otp_codes_purpose CHECK (purpose IN ('email_verification','phone_verification','password_reset','invitation','login_otp')),
    CONSTRAINT ck_otp_codes_channel CHECK (channel IN ('email','sms','whatsapp')),
    CONSTRAINT ck_otp_codes_attempts CHECK (attempts BETWEEN 0 AND 20)
);
CREATE INDEX ix_otp_codes_user ON otp_codes (user_id, purpose, created_at DESC);
COMMENT ON TABLE otp_codes IS 'NEW. OTP / magic-link / reset tokens (hashed) backing email_verified_at, phone_verified_at and password resets.';

-- ############################################################################
-- 8. EMPLOYEES
-- ############################################################################

-- 8.1 employees
CREATE TABLE employees (
    id                   UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id              UUID,
    employee_no          VARCHAR(30)  NOT NULL,
    branch_id            UUID         NOT NULL,
    department_id        UUID,
    designation          VARCHAR(100) NOT NULL,
    employment_type      VARCHAR(20)  NOT NULL,
    joining_date         DATE         NOT NULL,
    confirmation_date    DATE,
    leaving_date         DATE,
    employment_status    VARCHAR(20)  NOT NULL DEFAULT 'active',
    reporting_manager_id UUID,
    cnic_number          VARCHAR(15),
    created_at           TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ  NOT NULL DEFAULT now(),
    deleted_at           TIMESTAMPTZ,
    CONSTRAINT pk_employees PRIMARY KEY (id),
    CONSTRAINT uq_employees_user UNIQUE (user_id),
    CONSTRAINT uq_employees_no UNIQUE (employee_no),
    CONSTRAINT fk_employees_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_employees_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_employees_department FOREIGN KEY (department_id) REFERENCES departments (id) ON DELETE SET NULL,
    CONSTRAINT fk_employees_reporting_manager FOREIGN KEY (reporting_manager_id) REFERENCES employees (id) ON DELETE SET NULL,
    CONSTRAINT ck_employees_type CHECK (employment_type IN ('permanent','contract','probation','part_time','visiting','intern')),
    CONSTRAINT ck_employees_status CHECK (employment_status IN ('active','on_leave','suspended','resigned','terminated','retired')),
    CONSTRAINT ck_employees_dates CHECK ((confirmation_date IS NULL OR confirmation_date >= joining_date)
                                     AND (leaving_date IS NULL OR leaving_date >= joining_date)),
    CONSTRAINT ck_employees_not_self_manager CHECK (reporting_manager_id IS NULL OR reporting_manager_id <> id),
    CONSTRAINT ck_employees_cnic CHECK (cnic_number IS NULL OR cnic_number ~ '^[0-9]{5}-?[0-9]{7}-?[0-9]$')
);
CREATE UNIQUE INDEX uq_employees_cnic ON employees (cnic_number) WHERE cnic_number IS NOT NULL;
CREATE INDEX ix_employees_branch ON employees (branch_id, employment_status);
CREATE INDEX ix_employees_department ON employees (department_id);
CREATE INDEX ix_employees_manager ON employees (reporting_manager_id);
COMMENT ON TABLE  employees IS 'All staff (teaching and non-teaching). user_id NULL for staff without a login (e.g. drivers, guards).';
COMMENT ON COLUMN employees.cnic_number IS 'NEW. Sensitive. Restrict via column privileges / permission employees.cnic.view.';

-- close the branch <-> employee cycle
ALTER TABLE branches
    ADD CONSTRAINT fk_branches_branch_head FOREIGN KEY (branch_head_id) REFERENCES employees (id) ON DELETE SET NULL;

-- 8.2 teachers
CREATE TABLE teachers (
    id               UUID         NOT NULL DEFAULT gen_random_uuid(),
    employee_id      UUID         NOT NULL,
    qualification    VARCHAR(150) NOT NULL,
    specialization   VARCHAR(150),
    experience_years SMALLINT     NOT NULL DEFAULT 0,
    certification    TEXT,
    bio              TEXT,
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_teachers PRIMARY KEY (id),
    CONSTRAINT uq_teachers_employee UNIQUE (employee_id),
    CONSTRAINT fk_teachers_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE CASCADE,
    CONSTRAINT ck_teachers_experience CHECK (experience_years BETWEEN 0 AND 70)
);
COMMENT ON TABLE teachers IS 'Teaching-specific profile; 1:0..1 with employees.';

-- 8.3 employee_documents
CREATE TABLE employee_documents (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    employee_id   UUID         NOT NULL,
    document_type VARCHAR(50)  NOT NULL,
    file_name     VARCHAR(255),
    file_path     TEXT         NOT NULL,
    uploaded_by   UUID,
    verified_by   UUID,
    verified_at   TIMESTAMPTZ,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_employee_documents PRIMARY KEY (id),
    CONSTRAINT fk_employee_documents_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE CASCADE,
    CONSTRAINT fk_employee_documents_uploaded_by FOREIGN KEY (uploaded_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT fk_employee_documents_verified_by FOREIGN KEY (verified_by) REFERENCES users (id) ON DELETE SET NULL
);
CREATE INDEX ix_employee_documents_employee ON employee_documents (employee_id);
COMMENT ON TABLE employee_documents IS 'CV, degrees, CNIC copy, contracts... (1:N per employee).';

-- 8.5 leave_types
CREATE TABLE leave_types (
    id               UUID         NOT NULL DEFAULT gen_random_uuid(),
    name             VARCHAR(60)  NOT NULL,
    annual_allowance NUMERIC(5,1) NOT NULL DEFAULT 0,
    is_paid          BOOLEAN      NOT NULL DEFAULT TRUE,
    is_active        BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_leave_types PRIMARY KEY (id),
    CONSTRAINT uq_leave_types_name UNIQUE (name),
    CONSTRAINT ck_leave_types_allowance CHECK (annual_allowance >= 0)
);
COMMENT ON TABLE leave_types IS 'Leave categories (Casual, Sick, Maternity ...) with yearly allowance in days.';

-- 8.4 leaves
CREATE TABLE leaves (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    employee_id   UUID         NOT NULL,
    leave_type_id UUID         NOT NULL,
    start_date    DATE         NOT NULL,
    end_date      DATE         NOT NULL,
    total_days    NUMERIC(5,1) NOT NULL,
    reason        TEXT         NOT NULL,
    status        VARCHAR(20)  NOT NULL DEFAULT 'pending',
    approved_by   UUID,
    decided_at    TIMESTAMPTZ,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_leaves PRIMARY KEY (id),
    CONSTRAINT fk_leaves_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE CASCADE,
    CONSTRAINT fk_leaves_type FOREIGN KEY (leave_type_id) REFERENCES leave_types (id) ON DELETE RESTRICT,
    CONSTRAINT fk_leaves_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_leaves_dates CHECK (end_date >= start_date),
    CONSTRAINT ck_leaves_days CHECK (total_days > 0),
    CONSTRAINT ck_leaves_status CHECK (status IN ('pending','approved','rejected','cancelled'))
);
CREATE INDEX ix_leaves_employee ON leaves (employee_id, start_date);
CREATE INDEX ix_leaves_pending ON leaves (status) WHERE status = 'pending';
COMMENT ON TABLE leaves IS 'Leave applications of staff (1:N per employee).';

-- 8.6 staff_attendance
CREATE TABLE staff_attendance (
    id              UUID        NOT NULL DEFAULT gen_random_uuid(),
    employee_id     UUID        NOT NULL,
    attendance_date DATE        NOT NULL,
    check_in        TIMESTAMPTZ,
    check_out       TIMESTAMPTZ,
    status          VARCHAR(20) NOT NULL,
    remarks         TEXT,
    marked_by       UUID,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_staff_attendance PRIMARY KEY (id),
    CONSTRAINT uq_staff_attendance UNIQUE (employee_id, attendance_date),
    CONSTRAINT fk_staff_attendance_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE CASCADE,
    CONSTRAINT fk_staff_attendance_marked_by FOREIGN KEY (marked_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_staff_attendance_status CHECK (status IN ('present','absent','late','leave','half_day','holiday')),
    CONSTRAINT ck_staff_attendance_times CHECK (check_out IS NULL OR check_in IS NULL OR check_out >= check_in)
);
CREATE INDEX ix_staff_attendance_date ON staff_attendance (attendance_date);
COMMENT ON TABLE staff_attendance IS 'Daily staff attendance; one row per employee per date.';

-- 8.7 appraisals
CREATE TABLE appraisals (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    employee_id   UUID         NOT NULL,
    reviewer_id   UUID         NOT NULL,
    review_period VARCHAR(30)  NOT NULL,
    rating        NUMERIC(3,1) NOT NULL,
    comments      TEXT,
    review_date   DATE         NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_appraisals PRIMARY KEY (id),
    CONSTRAINT uq_appraisals UNIQUE (employee_id, review_period, reviewer_id),
    CONSTRAINT fk_appraisals_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE CASCADE,
    CONSTRAINT fk_appraisals_reviewer FOREIGN KEY (reviewer_id) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_appraisals_rating CHECK (rating BETWEEN 0 AND 10)
);
COMMENT ON TABLE appraisals IS 'Periodic appraisals (rating 0-10 scale; UI may map to 1-5).';

-- 8.8 emergency_contacts
CREATE TABLE emergency_contacts (
    id           UUID         NOT NULL DEFAULT gen_random_uuid(),
    employee_id  UUID         NOT NULL,
    contact_name VARCHAR(150) NOT NULL,
    relationship VARCHAR(50)  NOT NULL,
    phone        VARCHAR(20)  NOT NULL,
    address      TEXT,
    is_primary   BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_emergency_contacts PRIMARY KEY (id),
    CONSTRAINT fk_emergency_contacts_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE CASCADE
);
CREATE INDEX ix_emergency_contacts_employee ON emergency_contacts (employee_id);
COMMENT ON TABLE emergency_contacts IS 'Emergency contacts per employee (1:N).';

-- ############################################################################
-- 9. ACADEMICS
-- ############################################################################

-- 9.1 sessions
CREATE TABLE sessions (
    id         UUID        NOT NULL DEFAULT gen_random_uuid(),
    name       VARCHAR(30) NOT NULL,
    start_date DATE        NOT NULL,
    end_date   DATE        NOT NULL,
    is_current BOOLEAN     NOT NULL DEFAULT FALSE,
    status     VARCHAR(20) NOT NULL DEFAULT 'planned',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_sessions PRIMARY KEY (id),
    CONSTRAINT uq_sessions_name UNIQUE (name),
    CONSTRAINT ck_sessions_dates CHECK (end_date > start_date),
    CONSTRAINT ck_sessions_status CHECK (status IN ('planned','active','closed','archived'))
);
CREATE UNIQUE INDEX uq_sessions_current ON sessions (is_current) WHERE is_current;
COMMENT ON TABLE sessions IS 'Academic years, e.g. 2026-2027. Exactly one may be current.';

-- 9.2 terms
CREATE TABLE terms (
    id                  UUID        NOT NULL DEFAULT gen_random_uuid(),
    session_id UUID        NOT NULL,
    name                VARCHAR(50) NOT NULL,
    start_date          DATE        NOT NULL,
    end_date            DATE        NOT NULL,
    sequence            SMALLINT    NOT NULL,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_terms PRIMARY KEY (id),
    CONSTRAINT uq_terms_sequence UNIQUE (session_id, sequence),
    CONSTRAINT uq_terms_name UNIQUE (session_id, name),
    CONSTRAINT fk_terms_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE CASCADE,
    CONSTRAINT ck_terms_dates CHECK (end_date > start_date),
    CONSTRAINT ck_terms_sequence CHECK (sequence > 0)
);
COMMENT ON TABLE terms IS 'Terms within a session (First Term, Mid Term ...).';

-- 9.3 classes
CREATE TABLE classes (
    id          UUID        NOT NULL DEFAULT gen_random_uuid(),
    branch_id   UUID        NOT NULL,
    name        VARCHAR(50) NOT NULL,
    grade_level SMALLINT    NOT NULL,
    description TEXT,
    is_active   BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_classes PRIMARY KEY (id),
    CONSTRAINT uq_classes_name UNIQUE (branch_id, name),
    CONSTRAINT uq_classes_id_branch UNIQUE (id, branch_id),
    CONSTRAINT fk_classes_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT ck_classes_grade CHECK (grade_level BETWEEN -3 AND 16)
);
CREATE INDEX ix_classes_grade ON classes (branch_id, grade_level);
COMMENT ON TABLE  classes IS 'Grades offered by a branch (Playgroup, Nursery, Prep, Grade 1 ... Grade 12).';
COMMENT ON COLUMN classes.grade_level IS 'Ordering/promotion key: negative/zero for pre-school (e.g. -2 Playgroup, -1 Nursery, 0 Prep).';

-- 9.4 sections
CREATE TABLE sections (
    id               UUID        NOT NULL DEFAULT gen_random_uuid(),
    class_id         UUID        NOT NULL,
    name             VARCHAR(30) NOT NULL,
    capacity         SMALLINT    NOT NULL DEFAULT 40,
    class_teacher_id UUID,
    is_active        BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_sections PRIMARY KEY (id),
    CONSTRAINT uq_sections_name UNIQUE (class_id, name),
    CONSTRAINT uq_sections_id_class UNIQUE (id, class_id),
    CONSTRAINT fk_sections_class FOREIGN KEY (class_id) REFERENCES classes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_sections_class_teacher FOREIGN KEY (class_teacher_id) REFERENCES employees (id) ON DELETE SET NULL,
    CONSTRAINT ck_sections_capacity CHECK (capacity > 0)
);
CREATE INDEX ix_sections_class_teacher ON sections (class_teacher_id);
COMMENT ON TABLE sections IS 'Sections of a class (A, B, Blue ...).';

-- 9.5 subjects
CREATE TABLE subjects (
    id           UUID         NOT NULL DEFAULT gen_random_uuid(),
    name         VARCHAR(100) NOT NULL,
    subject_code VARCHAR(20)  NOT NULL,
    description  TEXT,
    subject_type VARCHAR(20)  NOT NULL DEFAULT 'theory',
    is_active    BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_subjects PRIMARY KEY (id),
    CONSTRAINT uq_subjects_code UNIQUE (subject_code),
    CONSTRAINT ck_subjects_type CHECK (subject_type IN ('theory','practical','theory_practical','activity','optional'))
);
COMMENT ON TABLE subjects IS 'Subject catalogue of the school.';

-- 9.6 class_subjects
CREATE TABLE class_subjects (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    class_id            UUID         NOT NULL,
    subject_id          UUID         NOT NULL,
    session_id UUID         NOT NULL,
    is_compulsory       BOOLEAN      NOT NULL DEFAULT TRUE,
    maximum_marks       NUMERIC(6,2) NOT NULL DEFAULT 100,
    passing_marks       NUMERIC(6,2) NOT NULL DEFAULT 33,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_class_subjects PRIMARY KEY (id),
    CONSTRAINT uq_class_subjects UNIQUE (class_id, subject_id, session_id),
    CONSTRAINT fk_class_subjects_class FOREIGN KEY (class_id) REFERENCES classes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_class_subjects_subject FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE RESTRICT,
    CONSTRAINT fk_class_subjects_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE RESTRICT,
    CONSTRAINT ck_class_subjects_marks CHECK (maximum_marks > 0 AND passing_marks >= 0 AND passing_marks <= maximum_marks)
);
CREATE INDEX ix_class_subjects_session ON class_subjects (session_id, class_id);
CREATE INDEX ix_class_subjects_subject ON class_subjects (subject_id);
COMMENT ON TABLE class_subjects IS 'Junction class <-> subject per academic session (curriculum).';

-- 9.7 teacher_subjects
CREATE TABLE teacher_subjects (
    id                  UUID        NOT NULL DEFAULT gen_random_uuid(),
    teacher_id          UUID        NOT NULL,
    class_subject_id    UUID        NOT NULL,
    section_id          UUID        NOT NULL,
    session_id UUID        NOT NULL,
    assigned_by         UUID,
    start_date          DATE        NOT NULL,
    end_date            DATE,
    is_active           BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_teacher_subjects PRIMARY KEY (id),
    CONSTRAINT uq_teacher_subjects UNIQUE (teacher_id, class_subject_id, section_id, start_date),
    CONSTRAINT uq_teacher_subjects_id_cs UNIQUE (id, class_subject_id),
    CONSTRAINT fk_teacher_subjects_teacher FOREIGN KEY (teacher_id) REFERENCES employees (id) ON DELETE RESTRICT,
    CONSTRAINT fk_teacher_subjects_class_subject FOREIGN KEY (class_subject_id) REFERENCES class_subjects (id) ON DELETE RESTRICT,
    CONSTRAINT fk_teacher_subjects_section FOREIGN KEY (section_id) REFERENCES sections (id) ON DELETE RESTRICT,
    CONSTRAINT fk_teacher_subjects_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE RESTRICT,
    CONSTRAINT fk_teacher_subjects_assigned_by FOREIGN KEY (assigned_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_teacher_subjects_dates CHECK (end_date IS NULL OR end_date >= start_date)
);
CREATE INDEX ix_teacher_subjects_teacher ON teacher_subjects (teacher_id, session_id);
CREATE INDEX ix_teacher_subjects_section ON teacher_subjects (section_id, class_subject_id);
COMMENT ON TABLE teacher_subjects IS 'Which teacher teaches which class-subject in which section. Section/class and session consistency enforced by trigger.';

-- 9.8 calendar_events
CREATE TABLE calendar_events (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    session_id UUID         NOT NULL,
    branch_id           UUID,
    title               VARCHAR(200) NOT NULL,
    event_type          VARCHAR(20)  NOT NULL,
    start_date          DATE         NOT NULL,
    end_date            DATE         NOT NULL,
    description         TEXT,
    created_by          UUID,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_calendar_events PRIMARY KEY (id),
    CONSTRAINT fk_calendar_events_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE CASCADE,
    CONSTRAINT fk_calendar_events_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE CASCADE,
    CONSTRAINT fk_calendar_events_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_calendar_events_type CHECK (event_type IN ('event','exam','holiday','meeting','activity','term_start','term_end','other')),
    CONSTRAINT ck_calendar_events_dates CHECK (end_date >= start_date)
);
CREATE INDEX ix_calendar_events_dates ON calendar_events (session_id, start_date);
COMMENT ON TABLE calendar_events IS 'Calendar events of an academic session; branch_id NULL = all branches.';

-- 9.9 holidays
CREATE TABLE holidays (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    branch_id   UUID,
    name        VARCHAR(150) NOT NULL,
    start_date  DATE         NOT NULL,
    end_date    DATE         NOT NULL,
    description TEXT,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_holidays PRIMARY KEY (id),
    CONSTRAINT fk_holidays_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE CASCADE,
    CONSTRAINT ck_holidays_dates CHECK (end_date >= start_date)
);
CREATE INDEX ix_holidays_dates ON holidays (start_date, end_date);
COMMENT ON TABLE holidays IS 'Holidays (attendance is not expected). branch_id NULL = whole school.';

-- 9.10 syllabus
CREATE TABLE syllabus (
    id               UUID         NOT NULL DEFAULT gen_random_uuid(),
    class_subject_id UUID         NOT NULL,
    title            VARCHAR(200) NOT NULL,
    description      TEXT,
    sequence         SMALLINT     NOT NULL DEFAULT 1,
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_syllabus PRIMARY KEY (id),
    CONSTRAINT uq_syllabus_sequence UNIQUE (class_subject_id, sequence),
    CONSTRAINT fk_syllabus_class_subject FOREIGN KEY (class_subject_id) REFERENCES class_subjects (id) ON DELETE CASCADE
);
COMMENT ON TABLE syllabus IS 'Syllabus units for a class-subject.';

-- 9.11 topics
CREATE TABLE topics (
    id              UUID         NOT NULL DEFAULT gen_random_uuid(),
    syllabus_id     UUID         NOT NULL,
    parent_topic_id UUID,
    topic_name      VARCHAR(200) NOT NULL,
    description     TEXT,
    sequence        SMALLINT     NOT NULL DEFAULT 1,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_topics PRIMARY KEY (id),
    CONSTRAINT fk_topics_syllabus FOREIGN KEY (syllabus_id) REFERENCES syllabus (id) ON DELETE CASCADE,
    CONSTRAINT fk_topics_parent FOREIGN KEY (parent_topic_id) REFERENCES topics (id) ON DELETE CASCADE,
    CONSTRAINT ck_topics_not_self CHECK (parent_topic_id IS NULL OR parent_topic_id <> id)
);
CREATE INDEX ix_topics_syllabus ON topics (syllabus_id, sequence);
CREATE INDEX ix_topics_parent ON topics (parent_topic_id);
COMMENT ON TABLE topics IS 'Topic tree of a syllabus (self-referencing for sub-topics).';

-- 9.12 lesson_plans
CREATE TABLE lesson_plans (
    id                    UUID         NOT NULL DEFAULT gen_random_uuid(),
    teacher_subject_id UUID         NOT NULL,
    topic_id     UUID,
    lesson_title          VARCHAR(200) NOT NULL,
    lesson_date           DATE         NOT NULL,
    objectives            TEXT,
    activities            TEXT,
    status                VARCHAR(20)  NOT NULL DEFAULT 'draft',
    created_by            UUID         NOT NULL,
    created_at            TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_lesson_plans PRIMARY KEY (id),
    CONSTRAINT fk_lesson_plans_assignment FOREIGN KEY (teacher_subject_id) REFERENCES teacher_subjects (id) ON DELETE CASCADE,
    CONSTRAINT fk_lesson_plans_topic FOREIGN KEY (topic_id) REFERENCES topics (id) ON DELETE SET NULL,
    CONSTRAINT fk_lesson_plans_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_lesson_plans_status CHECK (status IN ('draft','submitted','approved','delivered','cancelled'))
);
CREATE INDEX ix_lesson_plans_assignment ON lesson_plans (teacher_subject_id, lesson_date);
COMMENT ON TABLE lesson_plans IS 'Lesson plans written against a teaching assignment.';

-- ############################################################################
-- 7. STUDENTS AND PARENTS
-- ############################################################################

-- 7.1 students
CREATE TABLE students (
    id              UUID         NOT NULL DEFAULT gen_random_uuid(),
    admission_no    VARCHAR(30)  NOT NULL,
    registration_no VARCHAR(30),
    first_name      VARCHAR(80)  NOT NULL,
    middle_name     VARCHAR(80),
    last_name       VARCHAR(80),
    full_name       VARCHAR(250) GENERATED ALWAYS AS (
                        first_name || COALESCE(' ' || middle_name, '') || COALESCE(' ' || last_name, '')) STORED,
    date_of_birth   DATE         NOT NULL,
    gender          VARCHAR(10)  NOT NULL,
    blood_group     VARCHAR(3),
    religion        VARCHAR(30),
    nationality     VARCHAR(50)  NOT NULL DEFAULT 'Pakistani',
    b_form_number   VARCHAR(15),
    photo           TEXT,
    admission_date  DATE         NOT NULL,
    previous_school VARCHAR(200),
    status          VARCHAR(20)  NOT NULL DEFAULT 'active',
    created_by      UUID,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    deleted_at      TIMESTAMPTZ,
    CONSTRAINT pk_students PRIMARY KEY (id),
    CONSTRAINT uq_students_admission_no UNIQUE (admission_no),
    CONSTRAINT fk_students_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_students_gender CHECK (gender IN ('male','female','other')),
    CONSTRAINT ck_students_blood_group CHECK (blood_group IS NULL OR blood_group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CONSTRAINT ck_students_status CHECK (status IN ('active','withdrawn','graduated','transferred')),
    CONSTRAINT ck_students_bform CHECK (b_form_number IS NULL OR b_form_number ~ '^[0-9]{5}-?[0-9]{7}-?[0-9]$'),
    CONSTRAINT ck_students_dates CHECK (admission_date >= date_of_birth)
);
CREATE UNIQUE INDEX uq_students_registration_no ON students (registration_no) WHERE registration_no IS NOT NULL;
CREATE UNIQUE INDEX uq_students_bform ON students (b_form_number) WHERE b_form_number IS NOT NULL AND deleted_at IS NULL;
CREATE INDEX ix_students_status ON students (status) WHERE deleted_at IS NULL;
CREATE INDEX ix_students_full_name ON students (lower(full_name));
COMMENT ON TABLE  students IS 'Student master record (lifecycle: admission -> graduation). Class/section membership lives in enrollments.';
COMMENT ON COLUMN students.full_name IS 'Generated from first/middle/last name - never written directly (removes update anomaly).';
COMMENT ON COLUMN students.b_form_number IS 'NADRA B-Form (13 digits). PRIVATE: only roles with students.bform.view; exclude from student_list.';
COMMENT ON COLUMN students.last_name IS 'Nullable (changed from spec): many students have single-part names.';

-- 7.2 student_profiles
CREATE TABLE student_profiles (
    id                     UUID        NOT NULL DEFAULT gen_random_uuid(),
    student_id             UUID        NOT NULL,
    address                TEXT        NOT NULL,
    province               VARCHAR(50),
    district               VARCHAR(80),
    city                   VARCHAR(80),
    postal_code            VARCHAR(10),
    emergency_contact      VARCHAR(20) NOT NULL,
    medical_notes          TEXT,
    allergies              TEXT,
    additional_information JSONB       NOT NULL DEFAULT '{}'::jsonb,
    created_at             TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at             TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_student_profiles PRIMARY KEY (id),
    CONSTRAINT uq_student_profiles_student UNIQUE (student_id),
    CONSTRAINT fk_student_profiles_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE
);
COMMENT ON TABLE  student_profiles IS 'Extended student data (1:1).';
COMMENT ON COLUMN student_profiles.medical_notes IS 'PRIVATE medical data: requires students.medical.view; consider application-level encryption.';

-- 7.3 parents
CREATE TABLE parents (
    id                      UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id                 UUID         NOT NULL,
    occupation              VARCHAR(100),
    workplace               VARCHAR(150),
    cnic_number             VARCHAR(15),
    address                 TEXT,
    preferred_language      VARCHAR(10)  NOT NULL DEFAULT 'en',
    notification_preference JSONB        NOT NULL DEFAULT '{}'::jsonb,
    created_at              TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at              TIMESTAMPTZ  NOT NULL DEFAULT now(),
    deleted_at              TIMESTAMPTZ,
    CONSTRAINT pk_parents PRIMARY KEY (id),
    CONSTRAINT uq_parents_user UNIQUE (user_id),
    CONSTRAINT fk_parents_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_parents_cnic CHECK (cnic_number IS NULL OR cnic_number ~ '^[0-9]{5}-?[0-9]{7}-?[0-9]$')
);
CREATE UNIQUE INDEX uq_parents_cnic ON parents (cnic_number) WHERE cnic_number IS NOT NULL AND deleted_at IS NULL;
COMMENT ON TABLE  parents IS 'Parent/guardian persons (1:1 with a users login). Linked to students through guardians.';
COMMENT ON COLUMN parents.cnic_number IS 'Sensitive (NADRA CNIC). Restrict access.';

-- 7.4 guardians
CREATE TABLE guardians (
    id                        UUID        NOT NULL DEFAULT gen_random_uuid(),
    student_id                UUID        NOT NULL,
    parent_id                 UUID        NOT NULL,
    relationship              VARCHAR(20) NOT NULL,
    is_primary                BOOLEAN     NOT NULL DEFAULT FALSE,
    is_emergency_contact      BOOLEAN     NOT NULL DEFAULT FALSE,
    can_view_results          BOOLEAN     NOT NULL DEFAULT TRUE,
    can_view_fees             BOOLEAN     NOT NULL DEFAULT TRUE,
    can_pay_fees              BOOLEAN     NOT NULL DEFAULT TRUE,
    can_receive_notifications BOOLEAN     NOT NULL DEFAULT TRUE,
    access_status             VARCHAR(20) NOT NULL DEFAULT 'pending',
    approved_by               UUID,
    approved_at               TIMESTAMPTZ,
    created_at                TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at                TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_guardians PRIMARY KEY (id),
    CONSTRAINT uq_guardians UNIQUE (student_id, parent_id),
    CONSTRAINT fk_guardians_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE,
    CONSTRAINT fk_guardians_parent FOREIGN KEY (parent_id) REFERENCES parents (id) ON DELETE CASCADE,
    CONSTRAINT fk_guardians_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_guardians_relationship CHECK (relationship IN ('father','mother','guardian','grandfather','grandmother','brother','sister','uncle','aunt','other')),
    CONSTRAINT ck_guardians_access CHECK (access_status IN ('pending','approved','revoked','blocked')),
    CONSTRAINT ck_guardians_pay_requires_view CHECK (NOT can_pay_fees OR can_view_fees)
);
CREATE UNIQUE INDEX uq_guardians_one_primary ON guardians (student_id) WHERE is_primary;
CREATE INDEX ix_guardians_parent ON guardians (parent_id);
COMMENT ON TABLE guardians IS 'Junction students <-> parents (M:N) with per-link access rights. Parent-app authorisation MUST check this table.';

-- 7.6 admissions
CREATE TABLE admissions (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    application_number  VARCHAR(30)  NOT NULL,
    session_id UUID,
    student_name        VARCHAR(200) NOT NULL,
    date_of_birth       DATE         NOT NULL,
    gender              VARCHAR(10)  NOT NULL,
    guardian_name       VARCHAR(150) NOT NULL,
    guardian_phone      VARCHAR(20)  NOT NULL,
    guardian_email      VARCHAR(255),
    requested_class_id  UUID         NOT NULL,
    branch_id           UUID         NOT NULL,
    application_date    DATE         NOT NULL DEFAULT CURRENT_DATE,
    status              VARCHAR(20)  NOT NULL DEFAULT 'submitted',
    student_id          UUID,
    reviewed_by         UUID,
    reviewed_at         TIMESTAMPTZ,
    remarks             TEXT,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_admissions PRIMARY KEY (id),
    CONSTRAINT uq_admissions_number UNIQUE (application_number),
    CONSTRAINT fk_admissions_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE RESTRICT,
    CONSTRAINT fk_admissions_class FOREIGN KEY (requested_class_id, branch_id) REFERENCES classes (id, branch_id) ON DELETE RESTRICT,
    CONSTRAINT fk_admissions_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_admissions_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE SET NULL,
    CONSTRAINT fk_admissions_reviewed_by FOREIGN KEY (reviewed_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_admissions_gender CHECK (gender IN ('male','female','other')),
    CONSTRAINT ck_admissions_status CHECK (status IN ('submitted','under_review','test_scheduled','approved','rejected','waitlisted','admitted','withdrawn')),
    CONSTRAINT ck_admissions_admitted CHECK (status <> 'admitted' OR student_id IS NOT NULL)
);
CREATE INDEX ix_admissions_status ON admissions (branch_id, status, application_date);
CREATE INDEX ix_admissions_student ON admissions (student_id);
CREATE INDEX ix_admissions_phone ON admissions (guardian_phone);
COMMENT ON TABLE  admissions IS 'Admission pipeline. student_id is set when the applicant is admitted (Student -> Applications 1:N history).';

-- 7.7 enrollments
CREATE TABLE enrollments (
    id                  UUID        NOT NULL DEFAULT gen_random_uuid(),
    student_id          UUID        NOT NULL,
    session_id UUID        NOT NULL,
    branch_id           UUID        NOT NULL,
    class_id            UUID        NOT NULL,
    section_id          UUID        NOT NULL,
    roll_number         VARCHAR(20),
    admission_type      VARCHAR(20) NOT NULL DEFAULT 'new',
    enrollment_date     DATE        NOT NULL,
    end_date            DATE,
    status              VARCHAR(20) NOT NULL DEFAULT 'active',
    is_current          BOOLEAN     NOT NULL DEFAULT TRUE,
    created_by          UUID,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_enrollments PRIMARY KEY (id),
    CONSTRAINT uq_enrollments_id_student UNIQUE (id, student_id),
    CONSTRAINT fk_enrollments_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_enrollments_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE RESTRICT,
    CONSTRAINT fk_enrollments_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_enrollments_class FOREIGN KEY (class_id, branch_id) REFERENCES classes (id, branch_id) ON DELETE RESTRICT,
    CONSTRAINT fk_enrollments_section FOREIGN KEY (section_id, class_id) REFERENCES sections (id, class_id) ON DELETE RESTRICT,
    CONSTRAINT fk_enrollments_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_enrollments_admission_type CHECK (admission_type IN ('new','promoted','detained','transfer_in','readmission')),
    CONSTRAINT ck_enrollments_status CHECK (status IN ('active','promoted','detained','completed','transferred_out','withdrawn','cancelled')),
    CONSTRAINT ck_enrollments_current CHECK (NOT is_current OR status = 'active'),
    CONSTRAINT ck_enrollments_dates CHECK (end_date IS NULL OR end_date >= enrollment_date)
);
-- one enrollment per student per session, except rows closed by an intra-session transfer or cancellation
CREATE UNIQUE INDEX uq_enrollments_session ON enrollments (student_id, session_id)
    WHERE status NOT IN ('transferred_out','cancelled');
CREATE UNIQUE INDEX uq_enrollments_current ON enrollments (student_id) WHERE is_current;
CREATE UNIQUE INDEX uq_enrollments_roll ON enrollments (session_id, section_id, roll_number)
    WHERE roll_number IS NOT NULL AND status NOT IN ('transferred_out','cancelled');
CREATE INDEX ix_enrollments_section ON enrollments (section_id, session_id) WHERE is_current;
CREATE INDEX ix_enrollments_class ON enrollments (session_id, class_id);
COMMENT ON TABLE  enrollments IS 'Student membership of a class/section in a session; a NEW row per session/class (history is never overwritten).';
COMMENT ON COLUMN enrollments.class_id IS 'Denormalised for reporting; composite FKs guarantee section->class->branch consistency.';

-- 7.8 promotions
CREATE TABLE promotions (
    id                UUID        NOT NULL DEFAULT gen_random_uuid(),
    student_id        UUID        NOT NULL,
    old_enrollment_id UUID        NOT NULL,
    new_enrollment_id UUID        NOT NULL,
    promotion_type    VARCHAR(20) NOT NULL DEFAULT 'promoted',
    promotion_date    DATE        NOT NULL,
    promoted_by       UUID        NOT NULL,
    remarks           TEXT,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_promotions PRIMARY KEY (id),
    CONSTRAINT uq_promotions_old UNIQUE (old_enrollment_id),
    CONSTRAINT uq_promotions_new UNIQUE (new_enrollment_id),
    CONSTRAINT fk_promotions_old FOREIGN KEY (old_enrollment_id, student_id) REFERENCES enrollments (id, student_id) ON DELETE RESTRICT,
    CONSTRAINT fk_promotions_new FOREIGN KEY (new_enrollment_id, student_id) REFERENCES enrollments (id, student_id) ON DELETE RESTRICT,
    CONSTRAINT fk_promotions_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_promotions_promoted_by FOREIGN KEY (promoted_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_promotions_type CHECK (promotion_type IN ('promoted','detained','double_promoted')),
    CONSTRAINT ck_promotions_distinct CHECK (old_enrollment_id <> new_enrollment_id)
);
CREATE INDEX ix_promotions_student ON promotions (student_id);
COMMENT ON TABLE promotions IS 'Links an old enrollment to the next one. Composite FKs ensure both enrollments belong to the same student.';

-- 7.9 transfers
CREATE TABLE transfers (
    id                 UUID        NOT NULL DEFAULT gen_random_uuid(),
    student_id         UUID        NOT NULL,
    transfer_type      VARCHAR(20) NOT NULL DEFAULT 'internal',
    from_branch_id     UUID        NOT NULL,
    to_branch_id       UUID,
    from_enrollment_id UUID        NOT NULL,
    to_enrollment_id   UUID,
    destination_school VARCHAR(200),
    transfer_date      DATE        NOT NULL,
    reason             TEXT        NOT NULL,
    status             VARCHAR(20) NOT NULL DEFAULT 'requested',
    approved_by        UUID,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_transfers PRIMARY KEY (id),
    CONSTRAINT fk_transfers_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_transfers_from_branch FOREIGN KEY (from_branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_transfers_to_branch FOREIGN KEY (to_branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_transfers_from_enrollment FOREIGN KEY (from_enrollment_id, student_id) REFERENCES enrollments (id, student_id) ON DELETE RESTRICT,
    CONSTRAINT fk_transfers_to_enrollment FOREIGN KEY (to_enrollment_id, student_id) REFERENCES enrollments (id, student_id) ON DELETE RESTRICT,
    CONSTRAINT fk_transfers_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_transfers_type CHECK (transfer_type IN ('internal','external')),
    CONSTRAINT ck_transfers_status CHECK (status IN ('requested','approved','rejected','completed','cancelled')),
    CONSTRAINT ck_transfers_target CHECK (
        (transfer_type = 'internal' AND to_branch_id IS NOT NULL)
        OR (transfer_type = 'external' AND to_branch_id IS NULL AND to_enrollment_id IS NULL)),
    CONSTRAINT ck_transfers_approval CHECK (status NOT IN ('approved','completed') OR approved_by IS NOT NULL)
);
CREATE INDEX ix_transfers_student ON transfers (student_id);
COMMENT ON TABLE transfers IS 'Branch-to-branch (internal) or leaving-to-another-school (external) transfers.';

-- 7.10 student_status_history
CREATE TABLE student_status_history (
    id             UUID        NOT NULL DEFAULT gen_random_uuid(),
    student_id     UUID        NOT NULL,
    old_status     VARCHAR(20),
    new_status     VARCHAR(20) NOT NULL,
    effective_date DATE        NOT NULL,
    reason         TEXT,
    changed_by     UUID,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_student_status_history PRIMARY KEY (id),
    CONSTRAINT fk_student_status_history_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE,
    CONSTRAINT fk_student_status_history_changed_by FOREIGN KEY (changed_by) REFERENCES users (id) ON DELETE SET NULL
);
CREATE INDEX ix_student_status_history_student ON student_status_history (student_id, effective_date DESC);
COMMENT ON TABLE student_status_history IS 'Every change of students.status (written automatically by trigger).';

-- 7.5 + 17.4 student_documents  (MERGES student_documents_access)
CREATE TABLE student_documents (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    student_id          UUID         NOT NULL,
    document_type       VARCHAR(50)  NOT NULL,
    file_name           VARCHAR(255) NOT NULL,
    file_path           TEXT         NOT NULL,
    uploaded_by         UUID,
    verified_by         UUID,
    verified_at         TIMESTAMPTZ,
    verification_status VARCHAR(20)  NOT NULL DEFAULT 'pending',
    visible_to_parent   BOOLEAN      NOT NULL DEFAULT FALSE,
    published_by        UUID,
    published_at        TIMESTAMPTZ,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_student_documents PRIMARY KEY (id),
    CONSTRAINT fk_student_documents_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE,
    CONSTRAINT fk_student_documents_uploaded_by FOREIGN KEY (uploaded_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT fk_student_documents_verified_by FOREIGN KEY (verified_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT fk_student_documents_published_by FOREIGN KEY (published_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_student_documents_verification CHECK (verification_status IN ('pending','verified','rejected','not_required')),
    CONSTRAINT ck_student_documents_published CHECK (NOT visible_to_parent OR published_at IS NOT NULL)
);
CREATE INDEX ix_student_documents_student ON student_documents (student_id, document_type);
CREATE INDEX ix_student_documents_parent_visible ON student_documents (student_id) WHERE visible_to_parent;
COMMENT ON TABLE student_documents IS 'Student documents (B-Form copy, certificates, report cards). visible_to_parent/published_* replace the former student_documents_access table (view kept).';

-- ############################################################################
-- 6.x STAFF TASK DELEGATION
-- ############################################################################

-- staff_tasks
CREATE TABLE staff_tasks (
    id                  UUID        NOT NULL DEFAULT gen_random_uuid(),
    task_type           VARCHAR(50) NOT NULL,
    assigned_to_user_id UUID        NOT NULL,
    assigned_by_user_id UUID        NOT NULL,
    related_teacher_id  UUID,
    related_class_id    UUID,
    related_section_id  UUID,
    related_date        DATE,
    reason              TEXT        NOT NULL,
    status              VARCHAR(20) NOT NULL DEFAULT 'assigned',
    start_at            TIMESTAMPTZ,
    end_at              TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_staff_tasks PRIMARY KEY (id),
    CONSTRAINT fk_staff_tasks_assigned_to FOREIGN KEY (assigned_to_user_id) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_staff_tasks_assigned_by FOREIGN KEY (assigned_by_user_id) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_staff_tasks_teacher FOREIGN KEY (related_teacher_id) REFERENCES employees (id) ON DELETE SET NULL,
    CONSTRAINT fk_staff_tasks_class FOREIGN KEY (related_class_id) REFERENCES classes (id) ON DELETE SET NULL,
    CONSTRAINT fk_staff_tasks_section FOREIGN KEY (related_section_id) REFERENCES sections (id) ON DELETE SET NULL,
    CONSTRAINT ck_staff_tasks_type CHECK (task_type IN ('substitute_teaching','attendance_entry','marks_entry','homework_entry','invigilation','other')),
    CONSTRAINT ck_staff_tasks_status CHECK (status IN ('assigned','in_progress','completed','cancelled','expired')),
    CONSTRAINT ck_staff_tasks_window CHECK (end_at IS NULL OR start_at IS NULL OR end_at > start_at)
);
CREATE INDEX ix_staff_tasks_assignee ON staff_tasks (assigned_to_user_id, status);
CREATE INDEX ix_staff_tasks_date ON staff_tasks (related_date);
COMMENT ON TABLE staff_tasks IS 'Temporary delegation of a task (e.g. admin enters attendance for an absent teacher, substitute teaching).';

-- delegated_actions
CREATE TABLE delegated_actions (
    id                 UUID         NOT NULL DEFAULT gen_random_uuid(),
    staff_task_id UUID,
    performed_by       UUID         NOT NULL,
    performed_for      UUID,
    task_type          VARCHAR(50)  NOT NULL,
    module             VARCHAR(50)  NOT NULL,
    entity_type        VARCHAR(60)  NOT NULL,
    entity_id          UUID         NOT NULL,
    action             VARCHAR(50)  NOT NULL,
    reason             TEXT,
    metadata           JSONB        NOT NULL DEFAULT '{}'::jsonb,
    created_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_delegated_actions PRIMARY KEY (id),
    CONSTRAINT fk_delegated_actions_task FOREIGN KEY (staff_task_id) REFERENCES staff_tasks (id) ON DELETE SET NULL,
    CONSTRAINT fk_delegated_actions_performed_by FOREIGN KEY (performed_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_delegated_actions_performed_for FOREIGN KEY (performed_for) REFERENCES users (id) ON DELETE RESTRICT
);
CREATE INDEX ix_delegated_actions_entity ON delegated_actions (entity_type, entity_id);
CREATE INDEX ix_delegated_actions_performer ON delegated_actions (performed_by, created_at DESC);
COMMENT ON TABLE  delegated_actions IS 'Append-only record of work done ON BEHALF of another user ("attendance entered by School Admin for Mr. Ahmed''s class").';
COMMENT ON COLUMN delegated_actions.staff_task_id IS 'NEW. Links the action to the delegation that authorised it.';

-- ############################################################################
-- 10. ATTENDANCE
-- ############################################################################

-- 10.1 attendance_sheets
CREATE TABLE attendance_sheets (
    id                  UUID        NOT NULL DEFAULT gen_random_uuid(),
    branch_id           UUID        NOT NULL,
    class_id            UUID        NOT NULL,
    section_id          UUID        NOT NULL,
    session_id UUID        NOT NULL,
    attendance_date     DATE        NOT NULL,
    marked_by           UUID        NOT NULL,
    submitted_at        TIMESTAMPTZ,
    status              VARCHAR(20) NOT NULL DEFAULT 'draft',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_attendance_sheets PRIMARY KEY (id),
    CONSTRAINT uq_attendance_sheets UNIQUE (section_id, attendance_date),
    CONSTRAINT uq_attendance_sheets_id_date UNIQUE (id, attendance_date),
    CONSTRAINT fk_attendance_sheets_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_attendance_sheets_class FOREIGN KEY (class_id, branch_id) REFERENCES classes (id, branch_id) ON DELETE RESTRICT,
    CONSTRAINT fk_attendance_sheets_section FOREIGN KEY (section_id, class_id) REFERENCES sections (id, class_id) ON DELETE RESTRICT,
    CONSTRAINT fk_attendance_sheets_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE RESTRICT,
    CONSTRAINT fk_attendance_sheets_marked_by FOREIGN KEY (marked_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_attendance_sheets_status CHECK (status IN ('draft','submitted','locked')),
    CONSTRAINT ck_attendance_sheets_submitted CHECK (status = 'draft' OR submitted_at IS NOT NULL)
);
CREATE INDEX ix_attendance_sheets_date ON attendance_sheets (attendance_date, branch_id);
COMMENT ON TABLE attendance_sheets IS 'One attendance register per section per day.';

-- 10.2 attendance
CREATE TABLE attendance (
    id                    UUID        NOT NULL DEFAULT gen_random_uuid(),
    attendance_sheet_id UUID        NOT NULL,
    attendance_date       DATE        NOT NULL,
    student_id            UUID        NOT NULL,
    enrollment_id         UUID        NOT NULL,
    status                VARCHAR(10) NOT NULL,
    arrival_time          TIME,
    remarks               TEXT,
    marked_by             UUID        NOT NULL,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_attendance PRIMARY KEY (id),
    CONSTRAINT uq_attendance_session UNIQUE (attendance_sheet_id, enrollment_id),
    CONSTRAINT uq_attendance_enrollment_date UNIQUE (enrollment_id, attendance_date),
    CONSTRAINT fk_attendance_session FOREIGN KEY (attendance_sheet_id, attendance_date) REFERENCES attendance_sheets (id, attendance_date) ON DELETE CASCADE,
    CONSTRAINT fk_attendance_enrollment FOREIGN KEY (enrollment_id, student_id) REFERENCES enrollments (id, student_id) ON DELETE RESTRICT,
    CONSTRAINT fk_attendance_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_attendance_marked_by FOREIGN KEY (marked_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_attendance_status CHECK (status IN ('present','absent','late','leave','half_day'))
);
CREATE INDEX ix_attendance_student ON attendance (student_id, attendance_date DESC);
COMMENT ON TABLE  attendance IS 'Daily attendance mark per student. UNIQUE(enrollment_id, attendance_date) prevents duplicates.';
COMMENT ON COLUMN attendance.attendance_date IS 'Copied from the session; composite FK (attendance_sheet_id, attendance_date) keeps it identical.';

-- 10.3 attendance_periods
CREATE TABLE attendance_periods (
    id          UUID        NOT NULL DEFAULT gen_random_uuid(),
    class_id    UUID        NOT NULL,
    section_id  UUID        NOT NULL,
    period_name VARCHAR(50) NOT NULL,
    sequence    SMALLINT    NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_attendance_periods PRIMARY KEY (id),
    CONSTRAINT uq_attendance_periods UNIQUE (section_id, sequence),
    CONSTRAINT fk_attendance_periods_section FOREIGN KEY (section_id, class_id) REFERENCES sections (id, class_id) ON DELETE CASCADE,
    CONSTRAINT fk_attendance_periods_class FOREIGN KEY (class_id) REFERENCES classes (id) ON DELETE CASCADE,
    CONSTRAINT ck_attendance_periods_sequence CHECK (sequence > 0)
);
COMMENT ON TABLE attendance_periods IS 'Periods for period-wise attendance (optional mode).';

-- 10.4 period_attendance
CREATE TABLE period_attendance (
    id                    UUID        NOT NULL DEFAULT gen_random_uuid(),
    attendance_id UUID        NOT NULL,
    attendance_period_id  UUID        NOT NULL,
    status                VARCHAR(10) NOT NULL,
    marked_by             UUID        NOT NULL,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_period_attendance PRIMARY KEY (id),
    CONSTRAINT uq_period_attendance UNIQUE (attendance_id, attendance_period_id),
    CONSTRAINT fk_period_attendance_attendance FOREIGN KEY (attendance_id) REFERENCES attendance (id) ON DELETE CASCADE,
    CONSTRAINT fk_period_attendance_period FOREIGN KEY (attendance_period_id) REFERENCES attendance_periods (id) ON DELETE RESTRICT,
    CONSTRAINT fk_period_attendance_marked_by FOREIGN KEY (marked_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_period_attendance_status CHECK (status IN ('present','absent','late','leave'))
);
COMMENT ON TABLE period_attendance IS 'Per-period marks under a daily attendance row (1:N).';

-- 10.5 attendance_corrections
CREATE TABLE attendance_corrections (
    id                    UUID        NOT NULL DEFAULT gen_random_uuid(),
    attendance_id UUID        NOT NULL,
    requested_by          UUID        NOT NULL,
    old_status            VARCHAR(10) NOT NULL,
    requested_status      VARCHAR(10) NOT NULL,
    reason                TEXT        NOT NULL,
    approved_by           UUID,
    decided_at            TIMESTAMPTZ,
    status                VARCHAR(20) NOT NULL DEFAULT 'pending',
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_attendance_corrections PRIMARY KEY (id),
    CONSTRAINT fk_attendance_corrections_attendance FOREIGN KEY (attendance_id) REFERENCES attendance (id) ON DELETE CASCADE,
    CONSTRAINT fk_attendance_corrections_requested_by FOREIGN KEY (requested_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_attendance_corrections_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_attendance_corrections_status CHECK (status IN ('pending','approved','rejected')),
    CONSTRAINT ck_attendance_corrections_values CHECK (
        old_status IN ('present','absent','late','leave','half_day') AND requested_status IN ('present','absent','late','leave','half_day')
        AND old_status <> requested_status)
);
CREATE INDEX ix_attendance_corrections_pending ON attendance_corrections (status) WHERE status = 'pending';
COMMENT ON TABLE attendance_corrections IS 'Approval workflow for changing submitted attendance.';

-- ############################################################################
-- 11. TIMETABLE
-- ############################################################################

-- 11.3 rooms
CREATE TABLE rooms (
    id         UUID        NOT NULL DEFAULT gen_random_uuid(),
    branch_id  UUID        NOT NULL,
    room_name  VARCHAR(50) NOT NULL,
    room_type  VARCHAR(20) NOT NULL DEFAULT 'classroom',
    capacity   SMALLINT    NOT NULL,
    is_active  BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_rooms PRIMARY KEY (id),
    CONSTRAINT uq_rooms_name UNIQUE (branch_id, room_name),
    CONSTRAINT fk_rooms_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT ck_rooms_type CHECK (room_type IN ('classroom','lab','computer_lab','library','hall','playground','other')),
    CONSTRAINT ck_rooms_capacity CHECK (capacity > 0)
);
COMMENT ON TABLE rooms IS 'Physical rooms per branch.';

-- 11.1 timetables
CREATE TABLE timetables (
    id                  UUID        NOT NULL DEFAULT gen_random_uuid(),
    session_id UUID        NOT NULL,
    branch_id           UUID        NOT NULL,
    class_id            UUID        NOT NULL,
    section_id          UUID        NOT NULL,
    effective_from      DATE        NOT NULL,
    effective_to        DATE,
    status              VARCHAR(20) NOT NULL DEFAULT 'draft',
    created_by          UUID,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_timetables PRIMARY KEY (id),
    CONSTRAINT uq_timetables UNIQUE (section_id, effective_from),
    CONSTRAINT fk_timetables_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE RESTRICT,
    CONSTRAINT fk_timetables_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_timetables_class FOREIGN KEY (class_id, branch_id) REFERENCES classes (id, branch_id) ON DELETE RESTRICT,
    CONSTRAINT fk_timetables_section FOREIGN KEY (section_id, class_id) REFERENCES sections (id, class_id) ON DELETE RESTRICT,
    CONSTRAINT fk_timetables_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_timetables_status CHECK (status IN ('draft','active','archived')),
    CONSTRAINT ck_timetables_dates CHECK (effective_to IS NULL OR effective_to >= effective_from)
);
COMMENT ON TABLE timetables IS 'Versioned weekly timetable of a section (effective date range).';

-- 11.2 timetable_slots
CREATE TABLE timetable_slots (
    id                    UUID        NOT NULL DEFAULT gen_random_uuid(),
    timetable_id          UUID        NOT NULL,
    class_subject_id      UUID,
    teacher_subject_id UUID,
    room_id          UUID,
    period_type           VARCHAR(10) NOT NULL DEFAULT 'lesson',
    day_of_week           SMALLINT    NOT NULL,
    start_time            TIME        NOT NULL,
    end_time              TIME        NOT NULL,
    period_number         SMALLINT    NOT NULL,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_timetable_slots PRIMARY KEY (id),
    CONSTRAINT uq_timetable_slots UNIQUE (timetable_id, day_of_week, period_number),
    CONSTRAINT fk_timetable_slots_timetable FOREIGN KEY (timetable_id) REFERENCES timetables (id) ON DELETE CASCADE,
    CONSTRAINT fk_timetable_slots_class_subject FOREIGN KEY (class_subject_id) REFERENCES class_subjects (id) ON DELETE RESTRICT,
    CONSTRAINT fk_timetable_slots_assignment FOREIGN KEY (teacher_subject_id, class_subject_id) REFERENCES teacher_subjects (id, class_subject_id) ON DELETE RESTRICT,
    CONSTRAINT fk_timetable_slots_classroom FOREIGN KEY (room_id) REFERENCES rooms (id) ON DELETE SET NULL,
    CONSTRAINT ck_timetable_slots_type CHECK (period_type IN ('lesson','break','assembly','activity','free')),
    CONSTRAINT ck_timetable_slots_lesson CHECK (period_type <> 'lesson' OR (class_subject_id IS NOT NULL AND teacher_subject_id IS NOT NULL)),
    CONSTRAINT ck_timetable_slots_day CHECK (day_of_week BETWEEN 1 AND 7),
    CONSTRAINT ck_timetable_slots_time CHECK (end_time > start_time),
    CONSTRAINT ck_timetable_slots_number CHECK (period_number > 0)
);
CREATE INDEX ix_timetable_slots_assignment ON timetable_slots (teacher_subject_id, day_of_week);
CREATE INDEX ix_timetable_slots_classroom ON timetable_slots (room_id, day_of_week);
COMMENT ON TABLE  timetable_slots IS 'Slots of a timetable. Teacher/classroom/section overlap is rejected by trg_timetable_slots_conflict.';
COMMENT ON COLUMN timetable_slots.day_of_week IS 'ISO day: 1 = Monday ... 7 = Sunday.';
COMMENT ON COLUMN timetable_slots.period_type IS 'NEW. Breaks/assemblies have no subject or teacher.';

-- 11.4 substitutions
CREATE TABLE substitutions (
    id                    UUID        NOT NULL DEFAULT gen_random_uuid(),
    timetable_slot_id   UUID        NOT NULL,
    original_teacher_id   UUID        NOT NULL,
    substitute_teacher_id UUID        NOT NULL,
    substitution_date     DATE        NOT NULL,
    staff_task_id    UUID,
    reason                TEXT        NOT NULL,
    assigned_by           UUID        NOT NULL,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_substitutions PRIMARY KEY (id),
    CONSTRAINT uq_substitutions UNIQUE (timetable_slot_id, substitution_date),
    CONSTRAINT fk_substitutions_period FOREIGN KEY (timetable_slot_id) REFERENCES timetable_slots (id) ON DELETE CASCADE,
    CONSTRAINT fk_substitutions_original FOREIGN KEY (original_teacher_id) REFERENCES employees (id) ON DELETE RESTRICT,
    CONSTRAINT fk_substitutions_substitute FOREIGN KEY (substitute_teacher_id) REFERENCES employees (id) ON DELETE RESTRICT,
    CONSTRAINT fk_substitutions_task FOREIGN KEY (staff_task_id) REFERENCES staff_tasks (id) ON DELETE SET NULL,
    CONSTRAINT fk_substitutions_assigned_by FOREIGN KEY (assigned_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_substitutions_distinct CHECK (original_teacher_id <> substitute_teacher_id)
);
CREATE INDEX ix_substitutions_substitute ON substitutions (substitute_teacher_id, substitution_date);
COMMENT ON TABLE substitutions IS 'One-day replacement of a teacher for a period.';

-- 11.5 timetable_history
CREATE TABLE timetable_history (
    id                  UUID        NOT NULL DEFAULT gen_random_uuid(),
    timetable_slot_id UUID,
    timetable_id        UUID        NOT NULL,
    change_type         VARCHAR(10) NOT NULL,
    old_values          JSONB,
    new_values          JSONB,
    changed_by          UUID,
    changed_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_timetable_history PRIMARY KEY (id),
    CONSTRAINT fk_timetable_history_period FOREIGN KEY (timetable_slot_id) REFERENCES timetable_slots (id) ON DELETE SET NULL,
    CONSTRAINT fk_timetable_history_timetable FOREIGN KEY (timetable_id) REFERENCES timetables (id) ON DELETE CASCADE,
    CONSTRAINT fk_timetable_history_changed_by FOREIGN KEY (changed_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_timetable_history_type CHECK (change_type IN ('insert','update','delete'))
);
CREATE INDEX ix_timetable_history_timetable ON timetable_history (timetable_id, changed_at DESC);
COMMENT ON TABLE timetable_history IS 'History of timetable slot changes. timetable_id added so deleted slots keep their history.';

-- ############################################################################
-- 12. HOMEWORK AND ASSIGNMENTS
-- ############################################################################

-- 12.1 homework
CREATE TABLE homework (
    id                    UUID         NOT NULL DEFAULT gen_random_uuid(),
    teacher_subject_id UUID         NOT NULL,
    title                 VARCHAR(200) NOT NULL,
    description           TEXT         NOT NULL,
    assigned_date         DATE         NOT NULL DEFAULT CURRENT_DATE,
    due_date              DATE         NOT NULL,
    status                VARCHAR(20)  NOT NULL DEFAULT 'draft',
    created_by            UUID         NOT NULL,
    created_at            TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_homework PRIMARY KEY (id),
    CONSTRAINT fk_homework_assignment FOREIGN KEY (teacher_subject_id) REFERENCES teacher_subjects (id) ON DELETE RESTRICT,
    CONSTRAINT fk_homework_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_homework_status CHECK (status IN ('draft','published','closed','cancelled')),
    CONSTRAINT ck_homework_dates CHECK (due_date >= assigned_date)
);
CREATE INDEX ix_homework_assignment ON homework (teacher_subject_id, assigned_date DESC);
CREATE INDEX ix_homework_due ON homework (due_date) WHERE status = 'published';
COMMENT ON TABLE homework IS 'Homework posted by a teacher for their class-subject-section.';

-- 12.2 homework_files
CREATE TABLE homework_files (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    homework_id UUID         NOT NULL,
    file_name   VARCHAR(255) NOT NULL,
    file_path   TEXT         NOT NULL,
    uploaded_by UUID,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_homework_files PRIMARY KEY (id),
    CONSTRAINT fk_homework_files_homework FOREIGN KEY (homework_id) REFERENCES homework (id) ON DELETE CASCADE,
    CONSTRAINT fk_homework_files_uploaded_by FOREIGN KEY (uploaded_by) REFERENCES users (id) ON DELETE SET NULL
);
CREATE INDEX ix_homework_files_homework ON homework_files (homework_id);
COMMENT ON TABLE homework_files IS 'Files attached to homework (1:N).';

-- 12.3 assignments
CREATE TABLE assignments (
    id                    UUID         NOT NULL DEFAULT gen_random_uuid(),
    homework_id           UUID         NOT NULL,
    total_marks           NUMERIC(6,2) NOT NULL,
    submission_type       VARCHAR(10)  NOT NULL DEFAULT 'online',
    allow_late_submission BOOLEAN      NOT NULL DEFAULT FALSE,
    instructions          TEXT,
    created_at            TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_assignments PRIMARY KEY (id),
    CONSTRAINT fk_assignments_homework FOREIGN KEY (homework_id) REFERENCES homework (id) ON DELETE CASCADE,
    CONSTRAINT ck_assignments_marks CHECK (total_marks > 0),
    CONSTRAINT ck_assignments_type CHECK (submission_type IN ('online','offline','both'))
);
CREATE INDEX ix_assignments_homework ON assignments (homework_id);
COMMENT ON TABLE assignments IS 'Gradable task(s) attached to homework (1:N allowed for multiple assessment tasks).';

-- 12.4 submissions
CREATE TABLE submissions (
    id              UUID        NOT NULL DEFAULT gen_random_uuid(),
    assignment_id   UUID        NOT NULL,
    student_id      UUID        NOT NULL,
    submitted_by    UUID,
    submitted_at    TIMESTAMPTZ,
    submission_text TEXT,
    status          VARCHAR(20) NOT NULL DEFAULT 'pending',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_submissions PRIMARY KEY (id),
    CONSTRAINT uq_submissions UNIQUE (assignment_id, student_id),
    CONSTRAINT fk_submissions_assignment FOREIGN KEY (assignment_id) REFERENCES assignments (id) ON DELETE CASCADE,
    CONSTRAINT fk_submissions_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_submissions_submitted_by FOREIGN KEY (submitted_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_submissions_status CHECK (status IN ('pending','submitted','late','graded','returned','missing')),
    CONSTRAINT ck_submissions_submitted CHECK (status IN ('pending','missing') OR submitted_at IS NOT NULL)
);
CREATE INDEX ix_submissions_student ON submissions (student_id);
COMMENT ON TABLE  submissions IS 'A student''s submission for an assignment (one per student).';
COMMENT ON COLUMN submissions.submitted_by IS 'NEW. Parent or teacher user who uploaded on the student''s behalf.';

-- 12.5 submission_files
CREATE TABLE submission_files (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    submission_id UUID         NOT NULL,
    file_name     VARCHAR(255) NOT NULL,
    file_path     TEXT         NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_submission_files PRIMARY KEY (id),
    CONSTRAINT fk_submission_files_submission FOREIGN KEY (submission_id) REFERENCES submissions (id) ON DELETE CASCADE
);
CREATE INDEX ix_submission_files_submission ON submission_files (submission_id);
COMMENT ON TABLE submission_files IS 'Files uploaded with a submission (1:N).';

-- 12.6 grades
CREATE TABLE grades (
    id             UUID         NOT NULL DEFAULT gen_random_uuid(),
    submission_id  UUID         NOT NULL,
    marks_obtained NUMERIC(6,2) NOT NULL,
    feedback       TEXT,
    graded_by      UUID         NOT NULL,
    graded_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_grades PRIMARY KEY (id),
    CONSTRAINT uq_grades_submission UNIQUE (submission_id),
    CONSTRAINT fk_grades_submission FOREIGN KEY (submission_id) REFERENCES submissions (id) ON DELETE CASCADE,
    CONSTRAINT fk_grades_graded_by FOREIGN KEY (graded_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_grades_marks CHECK (marks_obtained >= 0)
);
COMMENT ON TABLE grades IS 'Grade of a submission (1:0..1). marks_obtained <= assignments.total_marks enforced by trigger.';

-- ############################################################################
-- 13. EXAMINATIONS AND RESULTS
-- ############################################################################

-- 13.7 grading_scales
CREATE TABLE grading_scales (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    name                VARCHAR(100) NOT NULL,
    description         TEXT,
    session_id UUID,
    is_default          BOOLEAN      NOT NULL DEFAULT FALSE,
    is_active           BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_grading_scales PRIMARY KEY (id),
    CONSTRAINT uq_grading_scales_name UNIQUE NULLS NOT DISTINCT (name, session_id),
    CONSTRAINT fk_grading_scales_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX uq_grading_scales_default ON grading_scales (is_default) WHERE is_default;
COMMENT ON TABLE grading_scales IS 'Grading systems (percentage bands, GPA, board-specific). Supports differing Pakistani assessment schemes.';

-- 13.8 grade_bands
CREATE TABLE grade_bands (
    id                 UUID         NOT NULL DEFAULT gen_random_uuid(),
    grading_scale_id   UUID         NOT NULL,
    minimum_percentage NUMERIC(5,2) NOT NULL,
    maximum_percentage NUMERIC(5,2) NOT NULL,
    grade              VARCHAR(5)   NOT NULL,
    grade_point        NUMERIC(3,2),
    remarks            VARCHAR(100),
    CONSTRAINT pk_grade_bands PRIMARY KEY (id),
    CONSTRAINT uq_grade_bands_grade UNIQUE (grading_scale_id, grade),
    CONSTRAINT fk_grade_bands_scale FOREIGN KEY (grading_scale_id) REFERENCES grading_scales (id) ON DELETE CASCADE,
    CONSTRAINT ck_grade_bands_range CHECK (minimum_percentage >= 0 AND maximum_percentage <= 100
        AND minimum_percentage <= maximum_percentage)
);
COMMENT ON TABLE grade_bands IS 'Bands of a grading scale (e.g. 80-100 = A+). Non-overlap enforced by trigger.';

-- 13.1 exams
CREATE TABLE exams (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    session_id UUID         NOT NULL,
    term_id    UUID,
    grading_scale_id    UUID,
    name                VARCHAR(150) NOT NULL,
    exam_type           VARCHAR(20)  NOT NULL,
    start_date          DATE         NOT NULL,
    end_date            DATE         NOT NULL,
    status              VARCHAR(20)  NOT NULL DEFAULT 'draft',
    created_by          UUID         NOT NULL,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_exams PRIMARY KEY (id),
    CONSTRAINT uq_exams_name UNIQUE (session_id, name),
    CONSTRAINT fk_exams_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE RESTRICT,
    CONSTRAINT fk_exams_term FOREIGN KEY (term_id) REFERENCES terms (id) ON DELETE RESTRICT,
    CONSTRAINT fk_exams_grading_scale FOREIGN KEY (grading_scale_id) REFERENCES grading_scales (id) ON DELETE RESTRICT,
    CONSTRAINT fk_exams_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_exams_type CHECK (exam_type IN ('monthly_test','term','mid_term','final','pre_board','unit_test','quiz','practical','other')),
    CONSTRAINT ck_exams_status CHECK (status IN ('draft','scheduled','ongoing','marks_entry','completed','published','cancelled')),
    CONSTRAINT ck_exams_dates CHECK (end_date >= start_date)
);
COMMENT ON TABLE  exams IS 'Examination events in a session/term.';
COMMENT ON COLUMN exams.grading_scale_id IS 'NEW. Scale used to grade this exam (NULL = school default scale).';

-- 13.2 exam_classes
CREATE TABLE exam_classes (
    id         UUID        NOT NULL DEFAULT gen_random_uuid(),
    exam_id    UUID        NOT NULL,
    class_id   UUID        NOT NULL,
    section_id UUID,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_exam_classes PRIMARY KEY (id),
    CONSTRAINT uq_exam_classes UNIQUE NULLS NOT DISTINCT (exam_id, class_id, section_id),
    CONSTRAINT fk_exam_classes_exam FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE,
    CONSTRAINT fk_exam_classes_class FOREIGN KEY (class_id) REFERENCES classes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_exam_classes_section FOREIGN KEY (section_id, class_id) REFERENCES sections (id, class_id) ON DELETE RESTRICT
);
COMMENT ON TABLE exam_classes IS 'Classes (or specific sections) sitting an exam. section_id NULL = all sections.';

-- 13.3 exam_papers
CREATE TABLE exam_papers (
    id               UUID         NOT NULL DEFAULT gen_random_uuid(),
    exam_id          UUID         NOT NULL,
    class_subject_id UUID         NOT NULL,
    total_marks      NUMERIC(6,2) NOT NULL,
    passing_marks    NUMERIC(6,2) NOT NULL,
    theory_marks     NUMERIC(6,2) NOT NULL,
    practical_marks  NUMERIC(6,2) NOT NULL DEFAULT 0,
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_exam_papers PRIMARY KEY (id),
    CONSTRAINT uq_exam_papers UNIQUE (exam_id, class_subject_id),
    CONSTRAINT fk_exam_papers_exam FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE,
    CONSTRAINT fk_exam_papers_class_subject FOREIGN KEY (class_subject_id) REFERENCES class_subjects (id) ON DELETE RESTRICT,
    CONSTRAINT ck_exam_papers_marks CHECK (total_marks > 0 AND passing_marks >= 0 AND passing_marks <= total_marks
        AND theory_marks >= 0 AND practical_marks >= 0 AND theory_marks + practical_marks = total_marks)
);
CREATE INDEX ix_exam_papers_class_subject ON exam_papers (class_subject_id);
COMMENT ON TABLE exam_papers IS 'Papers of an exam with mark distribution (theory + practical = total).';

-- 13.4 exam_schedules
CREATE TABLE exam_schedules (
    id              UUID        NOT NULL DEFAULT gen_random_uuid(),
    exam_paper_id UUID        NOT NULL,
    section_id      UUID,
    exam_date       DATE        NOT NULL,
    start_time      TIME        NOT NULL,
    end_time        TIME        NOT NULL,
    room_id         UUID,
    invigilator_id  UUID,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_exam_schedules PRIMARY KEY (id),
    CONSTRAINT fk_exam_schedules_exam_subject FOREIGN KEY (exam_paper_id) REFERENCES exam_papers (id) ON DELETE CASCADE,
    CONSTRAINT fk_exam_schedules_section FOREIGN KEY (section_id) REFERENCES sections (id) ON DELETE CASCADE,
    CONSTRAINT fk_exam_schedules_room FOREIGN KEY (room_id) REFERENCES rooms (id) ON DELETE SET NULL,
    CONSTRAINT fk_exam_schedules_invigilator FOREIGN KEY (invigilator_id) REFERENCES employees (id) ON DELETE SET NULL,
    CONSTRAINT ck_exam_schedules_time CHECK (end_time > start_time)
);
CREATE INDEX ix_exam_schedules_date ON exam_schedules (exam_date, room_id);
CREATE INDEX ix_exam_schedules_invigilator ON exam_schedules (invigilator_id, exam_date);
COMMENT ON TABLE exam_schedules IS 'Date/time/room sittings of an exam paper (1:N to allow per-section or multi-session sittings).';

-- 13.5 exam_registrations
CREATE TABLE exam_registrations (
    id            UUID        NOT NULL DEFAULT gen_random_uuid(),
    exam_id       UUID        NOT NULL,
    student_id    UUID        NOT NULL,
    enrollment_id UUID        NOT NULL,
    roll_number   VARCHAR(20),
    status        VARCHAR(20) NOT NULL DEFAULT 'registered',
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_exam_registrations PRIMARY KEY (id),
    CONSTRAINT uq_exam_registrations UNIQUE (exam_id, enrollment_id),
    CONSTRAINT fk_exam_registrations_exam FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE,
    CONSTRAINT fk_exam_registrations_enrollment FOREIGN KEY (enrollment_id, student_id) REFERENCES enrollments (id, student_id) ON DELETE RESTRICT,
    CONSTRAINT fk_exam_registrations_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT ck_exam_registrations_status CHECK (status IN ('registered','withheld','exempted','absent','cancelled'))
);
CREATE INDEX ix_exam_registrations_student ON exam_registrations (student_id);
COMMENT ON TABLE exam_registrations IS 'Students registered for an exam.';

-- 13.6 marks
CREATE TABLE marks (
    id                 UUID         NOT NULL DEFAULT gen_random_uuid(),
    exam_paper_id    UUID         NOT NULL,
    student_id         UUID         NOT NULL,
    enrollment_id      UUID         NOT NULL,
    attendance_status  VARCHAR(10)  NOT NULL DEFAULT 'present',
    theory_obtained    NUMERIC(6,2),
    practical_obtained NUMERIC(6,2),
    obtained_marks     NUMERIC(6,2) GENERATED ALWAYS AS (
                           CASE WHEN theory_obtained IS NULL AND practical_obtained IS NULL THEN NULL
                                ELSE COALESCE(theory_obtained, 0) + COALESCE(practical_obtained, 0) END) STORED,
    remarks            TEXT,
    entered_by         UUID         NOT NULL,
    approved_by        UUID,
    approved_at        TIMESTAMPTZ,
    approval_status    VARCHAR(20)  NOT NULL DEFAULT 'draft',
    created_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_marks PRIMARY KEY (id),
    CONSTRAINT uq_marks UNIQUE (exam_paper_id, enrollment_id),
    CONSTRAINT fk_marks_exam_subject FOREIGN KEY (exam_paper_id) REFERENCES exam_papers (id) ON DELETE CASCADE,
    CONSTRAINT fk_marks_enrollment FOREIGN KEY (enrollment_id, student_id) REFERENCES enrollments (id, student_id) ON DELETE RESTRICT,
    CONSTRAINT fk_marks_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_marks_entered_by FOREIGN KEY (entered_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_marks_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_marks_attendance CHECK (attendance_status IN ('present','absent','exempt')),
    CONSTRAINT ck_marks_values CHECK ((theory_obtained IS NULL OR theory_obtained >= 0) AND (practical_obtained IS NULL OR practical_obtained >= 0)),
    CONSTRAINT ck_marks_absent CHECK (attendance_status = 'present' OR (theory_obtained IS NULL AND practical_obtained IS NULL)),
    CONSTRAINT ck_marks_approval CHECK (approval_status IN ('draft','submitted','approved','rejected','locked'))
);
CREATE INDEX ix_marks_student ON marks (student_id);
COMMENT ON TABLE  marks IS 'Marks per student per exam paper. Upper bounds vs exam_papers checked by trigger.';
COMMENT ON COLUMN marks.obtained_marks IS 'Generated: theory_obtained + practical_obtained (removes inconsistency).';
COMMENT ON COLUMN marks.attendance_status IS 'NEW. Distinguishes absent (no marks) from zero marks.';

-- 13.9 report_cards
CREATE TABLE report_cards (
    id                 UUID         NOT NULL DEFAULT gen_random_uuid(),
    exam_id            UUID         NOT NULL,
    student_id         UUID         NOT NULL,
    enrollment_id      UUID         NOT NULL,
    total_marks        NUMERIC(8,2) NOT NULL,
    obtained_marks     NUMERIC(8,2) NOT NULL,
    percentage         NUMERIC(5,2) NOT NULL,
    grade              VARCHAR(5),
    position           INTEGER,
    attendance_summary JSONB        NOT NULL DEFAULT '{}'::jsonb,
    remarks            TEXT,
    file_path          TEXT,
    generated_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    generated_by       UUID         NOT NULL,
    published_at       TIMESTAMPTZ,
    status             VARCHAR(20)  NOT NULL DEFAULT 'generated',
    created_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_report_cards PRIMARY KEY (id),
    CONSTRAINT uq_report_cards UNIQUE (exam_id, enrollment_id),
    CONSTRAINT fk_report_cards_exam FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE RESTRICT,
    CONSTRAINT fk_report_cards_enrollment FOREIGN KEY (enrollment_id, student_id) REFERENCES enrollments (id, student_id) ON DELETE RESTRICT,
    CONSTRAINT fk_report_cards_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_report_cards_generated_by FOREIGN KEY (generated_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_report_cards_marks CHECK (total_marks > 0 AND obtained_marks >= 0 AND obtained_marks <= total_marks),
    CONSTRAINT ck_report_cards_percentage CHECK (percentage BETWEEN 0 AND 100),
    CONSTRAINT ck_report_cards_position CHECK (position IS NULL OR position > 0),
    CONSTRAINT ck_report_cards_status CHECK (status IN ('generated','reviewed','published','withheld','revoked')),
    CONSTRAINT ck_report_cards_published CHECK (status <> 'published' OR published_at IS NOT NULL)
);
CREATE INDEX ix_report_cards_student ON report_cards (student_id, generated_at DESC);
COMMENT ON TABLE report_cards IS 'Computed result snapshot per student per exam (deliberately denormalised: a published result must not change if marks are later edited).';

-- 13.10 published_results
CREATE TABLE published_results (
    id           UUID        NOT NULL DEFAULT gen_random_uuid(),
    exam_id      UUID        NOT NULL,
    class_id     UUID        NOT NULL,
    section_id   UUID,
    published_by UUID        NOT NULL,
    published_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    status       VARCHAR(20) NOT NULL DEFAULT 'published',
    CONSTRAINT pk_published_results PRIMARY KEY (id),
    CONSTRAINT uq_published_results UNIQUE NULLS NOT DISTINCT (exam_id, class_id, section_id),
    CONSTRAINT fk_published_results_exam FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE RESTRICT,
    CONSTRAINT fk_published_results_class FOREIGN KEY (class_id) REFERENCES classes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_published_results_section FOREIGN KEY (section_id, class_id) REFERENCES sections (id, class_id) ON DELETE RESTRICT,
    CONSTRAINT fk_published_results_published_by FOREIGN KEY (published_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_published_results_status CHECK (status IN ('scheduled','published','withdrawn'))
);
COMMENT ON TABLE published_results IS 'Publishing results of an exam to parents for a class/section.';

-- ############################################################################
-- 14.1 FEES
-- ############################################################################

-- fee_heads
CREATE TABLE fee_heads (
    id            UUID         NOT NULL DEFAULT gen_random_uuid(),
    name          VARCHAR(100) NOT NULL,
    description   TEXT,
    category_type VARCHAR(20)  NOT NULL,
    is_recurring  BOOLEAN      NOT NULL DEFAULT TRUE,
    account_id    UUID,
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_fee_heads PRIMARY KEY (id),
    CONSTRAINT uq_fee_heads_name UNIQUE (name),
    CONSTRAINT ck_fee_heads_type CHECK (category_type IN ('tuition','admission','examination','transport','laboratory','library','sports','fine','security_deposit','other'))
);
COMMENT ON TABLE  fee_heads IS 'Fee heads: Tuition, Admission, Examination, Transport, Laboratory ...';
COMMENT ON COLUMN fee_heads.account_id IS 'NEW. Income account credited when this fee is invoiced (FK added after accounts).';

-- fee_structures
CREATE TABLE fee_structures (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    name                VARCHAR(150) NOT NULL,
    session_id UUID         NOT NULL,
    class_id            UUID,
    branch_id           UUID,
    frequency           VARCHAR(20)  NOT NULL,
    effective_from      DATE         NOT NULL,
    effective_to        DATE,
    is_active           BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_fee_structures PRIMARY KEY (id),
    CONSTRAINT uq_fee_structures_name UNIQUE (session_id, name),
    CONSTRAINT fk_fee_structures_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE RESTRICT,
    CONSTRAINT fk_fee_structures_class FOREIGN KEY (class_id) REFERENCES classes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_fee_structures_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT ck_fee_structures_frequency CHECK (frequency IN ('one_time','monthly','bi_monthly','quarterly','half_yearly','yearly')),
    CONSTRAINT ck_fee_structures_dates CHECK (effective_to IS NULL OR effective_to >= effective_from)
);
CREATE INDEX ix_fee_structures_lookup ON fee_structures (session_id, class_id, branch_id);
COMMENT ON TABLE fee_structures IS 'Fee plan for a session, optionally per class/branch (NULL = applies to all).';

-- fee_items
CREATE TABLE fee_items (
    id               UUID          NOT NULL DEFAULT gen_random_uuid(),
    fee_structure_id UUID          NOT NULL,
    fee_head_id  UUID          NOT NULL,
    amount           NUMERIC(12,2) NOT NULL,
    is_mandatory     BOOLEAN       NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_fee_items PRIMARY KEY (id),
    CONSTRAINT uq_fee_items UNIQUE (fee_structure_id, fee_head_id),
    CONSTRAINT fk_fee_items_structure FOREIGN KEY (fee_structure_id) REFERENCES fee_structures (id) ON DELETE CASCADE,
    CONSTRAINT fk_fee_items_category FOREIGN KEY (fee_head_id) REFERENCES fee_heads (id) ON DELETE RESTRICT,
    CONSTRAINT ck_fee_items_amount CHECK (amount >= 0)
);
CREATE INDEX ix_fee_items_category ON fee_items (fee_head_id);
COMMENT ON TABLE fee_items IS 'Amount per fee head inside a fee structure.';

-- student_fees
CREATE TABLE student_fees (
    id               UUID        NOT NULL DEFAULT gen_random_uuid(),
    student_id       UUID        NOT NULL,
    enrollment_id    UUID        NOT NULL,
    fee_structure_id UUID        NOT NULL,
    assigned_date    DATE        NOT NULL DEFAULT CURRENT_DATE,
    effective_from   DATE        NOT NULL,
    effective_to     DATE,
    is_active        BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_student_fees PRIMARY KEY (id),
    CONSTRAINT uq_student_fees UNIQUE (enrollment_id, fee_structure_id, effective_from),
    CONSTRAINT fk_student_fees_enrollment FOREIGN KEY (enrollment_id, student_id) REFERENCES enrollments (id, student_id) ON DELETE RESTRICT,
    CONSTRAINT fk_student_fees_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_student_fees_structure FOREIGN KEY (fee_structure_id) REFERENCES fee_structures (id) ON DELETE RESTRICT,
    CONSTRAINT ck_student_fees_dates CHECK (effective_to IS NULL OR effective_to >= effective_from)
);
CREATE INDEX ix_student_fees_student ON student_fees (student_id);
CREATE INDEX ix_student_fees_structure ON student_fees (fee_structure_id);
COMMENT ON TABLE student_fees IS 'Which fee structure applies to which enrollment and when.';

-- invoices
CREATE TABLE invoices (
    id              UUID          NOT NULL DEFAULT gen_random_uuid(),
    invoice_number  VARCHAR(40)   NOT NULL,
    student_id      UUID          NOT NULL,
    enrollment_id   UUID          NOT NULL,
    branch_id       UUID          NOT NULL,
    billing_period  VARCHAR(20)   NOT NULL,
    issue_date      DATE          NOT NULL DEFAULT CURRENT_DATE,
    due_date        DATE          NOT NULL,
    subtotal        NUMERIC(12,2) NOT NULL DEFAULT 0,
    discount_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
    fine_amount     NUMERIC(12,2) NOT NULL DEFAULT 0,
    total_amount    NUMERIC(12,2) GENERATED ALWAYS AS (subtotal - discount_amount + fine_amount) STORED,
    paid_amount     NUMERIC(12,2) NOT NULL DEFAULT 0,
    balance_amount  NUMERIC(12,2) GENERATED ALWAYS AS (subtotal - discount_amount + fine_amount - paid_amount) STORED,
    status          VARCHAR(20)   NOT NULL DEFAULT 'draft',
    generated_by    UUID          NOT NULL,
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_invoices PRIMARY KEY (id),
    CONSTRAINT uq_invoices_number UNIQUE (invoice_number),
    CONSTRAINT fk_invoices_enrollment FOREIGN KEY (enrollment_id, student_id) REFERENCES enrollments (id, student_id) ON DELETE RESTRICT,
    CONSTRAINT fk_invoices_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_invoices_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_invoices_generated_by FOREIGN KEY (generated_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_invoices_amounts CHECK (subtotal >= 0 AND discount_amount >= 0 AND fine_amount >= 0
        AND discount_amount <= subtotal AND paid_amount >= 0
        AND paid_amount <= subtotal - discount_amount + fine_amount),
    CONSTRAINT ck_invoices_status CHECK (status IN ('draft','issued','partially_paid','paid','overdue','cancelled','void')),
    CONSTRAINT ck_invoices_dates CHECK (due_date >= issue_date)
);
CREATE INDEX ix_invoices_student ON invoices (student_id, issue_date DESC);
CREATE INDEX ix_invoices_outstanding ON invoices (branch_id, due_date) WHERE status IN ('issued','partially_paid','overdue');
CREATE INDEX ix_invoices_period ON invoices (billing_period, branch_id);
COMMENT ON TABLE  invoices IS 'Student fee invoices; amounts are a snapshot at billing time. paid_amount is maintained from payment_allocations by trigger.';
COMMENT ON COLUMN invoices.billing_period IS 'e.g. 2026-09 for monthly, 2026-Q3, 2026-27 for yearly.';

-- invoice_items
CREATE TABLE invoice_items (
    id              UUID          NOT NULL DEFAULT gen_random_uuid(),
    invoice_id      UUID          NOT NULL,
    fee_head_id UUID          NOT NULL,
    description     VARCHAR(255)  NOT NULL,
    quantity        NUMERIC(8,2)  NOT NULL DEFAULT 1,
    unit_amount     NUMERIC(12,2) NOT NULL,
    total_amount    NUMERIC(12,2) GENERATED ALWAYS AS (round(quantity * unit_amount, 2)) STORED,
    CONSTRAINT pk_invoice_items PRIMARY KEY (id),
    CONSTRAINT fk_invoice_items_invoice FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE CASCADE,
    CONSTRAINT fk_invoice_items_category FOREIGN KEY (fee_head_id) REFERENCES fee_heads (id) ON DELETE RESTRICT,
    CONSTRAINT ck_invoice_items_values CHECK (quantity > 0 AND unit_amount >= 0)
);
CREATE INDEX ix_invoice_items_invoice ON invoice_items (invoice_id);
CREATE INDEX ix_invoice_items_category ON invoice_items (fee_head_id);
COMMENT ON TABLE invoice_items IS 'Lines of an invoice (snapshot of fee amounts at billing). invoice.subtotal is recalculated from these by trigger.';

-- payments
CREATE TABLE payments (
    id                    UUID          NOT NULL DEFAULT gen_random_uuid(),
    student_id            UUID          NOT NULL,
    receipt_number        VARCHAR(40)   NOT NULL,
    amount                NUMERIC(12,2) NOT NULL,
    payment_date          TIMESTAMPTZ   NOT NULL DEFAULT now(),
    payment_method        VARCHAR(20)   NOT NULL,
    transaction_reference VARCHAR(100),
    provider_reference    VARCHAR(150),
    collected_by          UUID,
    paid_by_parent_id     UUID,
    status                VARCHAR(20)   NOT NULL DEFAULT 'pending',
    notes                 TEXT,
    created_at            TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_payments PRIMARY KEY (id),
    CONSTRAINT uq_payments_receipt UNIQUE (receipt_number),
    CONSTRAINT fk_payments_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_payments_collected_by FOREIGN KEY (collected_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_payments_parent FOREIGN KEY (paid_by_parent_id) REFERENCES parents (id) ON DELETE SET NULL,
    CONSTRAINT ck_payments_amount CHECK (amount > 0),
    CONSTRAINT ck_payments_method CHECK (payment_method IN ('cash','bank_deposit','bank_transfer','cheque','card','jazzcash','easypaisa','raast','online_other')),
    CONSTRAINT ck_payments_status CHECK (status IN ('pending','confirmed','failed','cancelled','refunded','partially_refunded','reversed')),
    CONSTRAINT ck_payments_collector CHECK (collected_by IS NOT NULL OR payment_method NOT IN ('cash','cheque'))
);
CREATE UNIQUE INDEX uq_payments_provider_ref ON payments (payment_method, provider_reference) WHERE provider_reference IS NOT NULL;
CREATE INDEX ix_payments_student ON payments (student_id, payment_date DESC);
CREATE INDEX ix_payments_date ON payments (payment_date) WHERE status = 'confirmed';
COMMENT ON TABLE  payments IS 'Money received. Confirmed payments are immutable (trigger); corrections use refunds / status reversed.';
COMMENT ON COLUMN payments.collected_by IS 'Cashier for counter payments; NULL allowed for online gateway payments.';
COMMENT ON COLUMN payments.paid_by_parent_id IS 'NEW. Parent who paid via the parent app (guardians.can_pay_fees must be true - application check).';

-- payment_allocations
CREATE TABLE payment_allocations (
    id               UUID          NOT NULL DEFAULT gen_random_uuid(),
    payment_id       UUID          NOT NULL,
    invoice_id       UUID          NOT NULL,
    allocated_amount NUMERIC(12,2) NOT NULL,
    created_at       TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_payment_allocations PRIMARY KEY (id),
    CONSTRAINT uq_payment_allocations UNIQUE (payment_id, invoice_id),
    CONSTRAINT fk_payment_allocations_payment FOREIGN KEY (payment_id) REFERENCES payments (id) ON DELETE RESTRICT,
    CONSTRAINT fk_payment_allocations_invoice FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE RESTRICT,
    CONSTRAINT ck_payment_allocations_amount CHECK (allocated_amount > 0)
);
CREATE INDEX ix_payment_allocations_invoice ON payment_allocations (invoice_id);
COMMENT ON TABLE payment_allocations IS 'Splits a payment across invoices (M:N payments <-> invoices). Sum per payment <= payment.amount (trigger).';

-- discounts
CREATE TABLE discounts (
    id              UUID          NOT NULL DEFAULT gen_random_uuid(),
    student_id      UUID          NOT NULL,
    fee_head_id UUID,
    discount_type   VARCHAR(20)   NOT NULL,
    discount_value  NUMERIC(12,2) NOT NULL,
    reason          TEXT          NOT NULL,
    approved_by     UUID          NOT NULL,
    start_date      DATE          NOT NULL,
    end_date        DATE,
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_discounts PRIMARY KEY (id),
    CONSTRAINT fk_discounts_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE,
    CONSTRAINT fk_discounts_category FOREIGN KEY (fee_head_id) REFERENCES fee_heads (id) ON DELETE RESTRICT,
    CONSTRAINT fk_discounts_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_discounts_type CHECK (discount_type IN ('percentage','fixed')),
    CONSTRAINT ck_discounts_value CHECK (discount_value > 0 AND (discount_type <> 'percentage' OR discount_value <= 100)),
    CONSTRAINT ck_discounts_dates CHECK (end_date IS NULL OR end_date >= start_date)
);
CREATE INDEX ix_discounts_student ON discounts (student_id, start_date);
COMMENT ON TABLE discounts IS 'Concessions (sibling, merit, staff-child ...). fee_head_id NULL = applies to all heads.';

-- invoice_adjustments
CREATE TABLE invoice_adjustments (
    id              UUID          NOT NULL DEFAULT gen_random_uuid(),
    invoice_id      UUID          NOT NULL,
    adjustment_type VARCHAR(20)   NOT NULL,
    amount          NUMERIC(12,2) NOT NULL,
    reason          TEXT          NOT NULL,
    approved_by     UUID          NOT NULL,
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_invoice_adjustments PRIMARY KEY (id),
    CONSTRAINT fk_invoice_adjustments_invoice FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE RESTRICT,
    CONSTRAINT fk_invoice_adjustments_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_invoice_adjustments_type CHECK (adjustment_type IN ('discount','waiver','fine','late_fee','correction_increase','correction_decrease')),
    CONSTRAINT ck_invoice_adjustments_amount CHECK (amount > 0)
);
CREATE INDEX ix_invoice_adjustments_invoice ON invoice_adjustments (invoice_id);
COMMENT ON TABLE invoice_adjustments IS 'Auditable changes to an issued invoice (instead of silently editing it).';

-- refunds
CREATE TABLE refunds (
    id            UUID          NOT NULL DEFAULT gen_random_uuid(),
    payment_id    UUID          NOT NULL,
    amount        NUMERIC(12,2) NOT NULL,
    refund_date   DATE          NOT NULL,
    refund_method VARCHAR(20),
    refund_reason TEXT          NOT NULL,
    approved_by   UUID          NOT NULL,
    status        VARCHAR(20)   NOT NULL DEFAULT 'pending',
    created_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_refunds PRIMARY KEY (id),
    CONSTRAINT fk_refunds_payment FOREIGN KEY (payment_id) REFERENCES payments (id) ON DELETE RESTRICT,
    CONSTRAINT fk_refunds_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_refunds_amount CHECK (amount > 0),
    CONSTRAINT ck_refunds_status CHECK (status IN ('pending','approved','processed','rejected'))
);
CREATE INDEX ix_refunds_payment ON refunds (payment_id);
COMMENT ON TABLE refunds IS 'Refunds against a payment (1:N). Total refunds <= payment amount (trigger).';

-- online_payments
CREATE TABLE online_payments (
    id                      UUID          NOT NULL DEFAULT gen_random_uuid(),
    payment_id              UUID,
    invoice_id              UUID,
    provider                VARCHAR(30)   NOT NULL,
    provider_transaction_id VARCHAR(150),
    request_reference       VARCHAR(100)  NOT NULL,
    amount                  NUMERIC(12,2) NOT NULL,
    status                  VARCHAR(20)   NOT NULL DEFAULT 'initiated',
    verified_at             TIMESTAMPTZ,
    raw_response            JSONB,
    created_at              TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at              TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_online_payments PRIMARY KEY (id),
    CONSTRAINT uq_online_payments_request UNIQUE (provider, request_reference),
    CONSTRAINT fk_online_payments_payment FOREIGN KEY (payment_id) REFERENCES payments (id) ON DELETE SET NULL,
    CONSTRAINT fk_online_payments_invoice FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE SET NULL,
    CONSTRAINT ck_online_payments_amount CHECK (amount > 0),
    CONSTRAINT ck_online_payments_status CHECK (status IN ('initiated','pending','succeeded','failed','cancelled','expired'))
);
CREATE UNIQUE INDEX uq_online_payments_provider_txn ON online_payments (provider, provider_transaction_id)
    WHERE provider_transaction_id IS NOT NULL;
COMMENT ON TABLE  online_payments IS 'Online gateway attempts (JazzCash, Easypaisa, cards...). A fee_payment is created only after a verified callback.';
COMMENT ON COLUMN online_payments.raw_response IS 'Gateway payload; must be stripped of card/PII data before storage.';

-- payment_reminders
CREATE TABLE payment_reminders (
    id            UUID        NOT NULL DEFAULT gen_random_uuid(),
    invoice_id    UUID        NOT NULL,
    reminder_type VARCHAR(20) NOT NULL,
    channel       VARCHAR(10) NOT NULL DEFAULT 'sms',
    scheduled_at  TIMESTAMPTZ NOT NULL,
    sent_at       TIMESTAMPTZ,
    status        VARCHAR(20) NOT NULL DEFAULT 'scheduled',
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_payment_reminders PRIMARY KEY (id),
    CONSTRAINT fk_payment_reminders_invoice FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE CASCADE,
    CONSTRAINT ck_payment_reminders_type CHECK (reminder_type IN ('before_due','on_due','overdue','final_notice')),
    CONSTRAINT ck_payment_reminders_channel CHECK (channel IN ('sms','whatsapp','email','push','in_app')),
    CONSTRAINT ck_payment_reminders_status CHECK (status IN ('scheduled','sent','failed','cancelled'))
);
CREATE INDEX ix_payment_reminders_due ON payment_reminders (scheduled_at) WHERE status = 'scheduled';
CREATE INDEX ix_payment_reminders_invoice ON payment_reminders (invoice_id);
COMMENT ON TABLE payment_reminders IS 'Scheduled payment reminders per invoice.';

-- receipt_templates
CREATE TABLE receipt_templates (
    id                     UUID         NOT NULL DEFAULT gen_random_uuid(),
    template_name          VARCHAR(100) NOT NULL,
    template_configuration JSONB        NOT NULL DEFAULT '{}'::jsonb,
    is_default             BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at             TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at             TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_receipt_templates PRIMARY KEY (id),
    CONSTRAINT uq_receipt_templates_name UNIQUE (template_name)
);
CREATE UNIQUE INDEX uq_receipt_templates_default ON receipt_templates (is_default) WHERE is_default;
COMMENT ON TABLE receipt_templates IS 'Layouts for printed vouchers/receipts (one default).';

-- ############################################################################
-- 14.2 ACCOUNTING (double entry)
-- ############################################################################

-- accounts
CREATE TABLE accounts (
    id                UUID         NOT NULL DEFAULT gen_random_uuid(),
    account_code      VARCHAR(20)  NOT NULL,
    account_name      VARCHAR(150) NOT NULL,
    account_type      VARCHAR(10)  NOT NULL,
    parent_account_id UUID,
    is_active         BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_accounts PRIMARY KEY (id),
    CONSTRAINT uq_accounts_code UNIQUE (account_code),
    CONSTRAINT fk_accounts_parent FOREIGN KEY (parent_account_id) REFERENCES accounts (id) ON DELETE RESTRICT,
    CONSTRAINT ck_accounts_type CHECK (account_type IN ('asset','liability','equity','income','expense')),
    CONSTRAINT ck_accounts_not_self CHECK (parent_account_id IS NULL OR parent_account_id <> id)
);
CREATE INDEX ix_accounts_parent ON accounts (parent_account_id);
COMMENT ON TABLE accounts IS 'Chart of accounts (self-referencing hierarchy).';

ALTER TABLE fee_heads
    ADD CONSTRAINT fk_fee_heads_account FOREIGN KEY (account_id) REFERENCES accounts (id) ON DELETE SET NULL;

-- accounting_periods
CREATE TABLE accounting_periods (
    id         UUID        NOT NULL DEFAULT gen_random_uuid(),
    name       VARCHAR(50) NOT NULL,
    start_date DATE        NOT NULL,
    end_date   DATE        NOT NULL,
    status     VARCHAR(10) NOT NULL DEFAULT 'open',
    closed_by  UUID,
    closed_at  TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_accounting_periods PRIMARY KEY (id),
    CONSTRAINT uq_accounting_periods_name UNIQUE (name),
    CONSTRAINT uq_accounting_periods_start UNIQUE (start_date),
    CONSTRAINT fk_accounting_periods_closed_by FOREIGN KEY (closed_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_accounting_periods_dates CHECK (end_date >= start_date),
    CONSTRAINT ck_accounting_periods_status CHECK (status IN ('open','closed','locked'))
);
COMMENT ON TABLE accounting_periods IS 'Financial periods (usually months). Posting into closed/locked periods is blocked by trigger.';

-- journal_entries
CREATE TABLE journal_entries (
    id                   UUID        NOT NULL DEFAULT gen_random_uuid(),
    entry_number         VARCHAR(30) NOT NULL,
    accounting_period_id UUID        NOT NULL,
    entry_date           DATE        NOT NULL,
    description          TEXT        NOT NULL,
    source_type          VARCHAR(40),
    source_id            UUID,
    reversal_of_id       UUID,
    created_by           UUID        NOT NULL,
    posted_by            UUID,
    posted_at            TIMESTAMPTZ,
    status               VARCHAR(10) NOT NULL DEFAULT 'draft',
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_journal_entries PRIMARY KEY (id),
    CONSTRAINT uq_journal_entries_number UNIQUE (entry_number),
    CONSTRAINT fk_journal_entries_period FOREIGN KEY (accounting_period_id) REFERENCES accounting_periods (id) ON DELETE RESTRICT,
    CONSTRAINT fk_journal_entries_reversal FOREIGN KEY (reversal_of_id) REFERENCES journal_entries (id) ON DELETE RESTRICT,
    CONSTRAINT fk_journal_entries_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_journal_entries_posted_by FOREIGN KEY (posted_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_journal_entries_status CHECK (status IN ('draft','posted','reversed','void')),
    CONSTRAINT ck_journal_entries_posted CHECK (status = 'draft' OR status = 'void' OR posted_at IS NOT NULL)
);
CREATE INDEX ix_journal_entries_period ON journal_entries (accounting_period_id, entry_date);
CREATE INDEX ix_journal_entries_source ON journal_entries (source_type, source_id);
COMMENT ON TABLE  journal_entries IS 'Journal headers. A posted entry must balance (debit = credit) and becomes immutable (triggers). Corrections = reversal entries.';
COMMENT ON COLUMN journal_entries.source_type IS 'Polymorphic origin: fee_payment, fee_invoice, expense, payroll_run, fee_refund ...';

-- journal_lines
CREATE TABLE journal_lines (
    id               UUID          NOT NULL DEFAULT gen_random_uuid(),
    journal_entry_id UUID          NOT NULL,
    account_id       UUID          NOT NULL,
    debit            NUMERIC(14,2) NOT NULL DEFAULT 0,
    credit           NUMERIC(14,2) NOT NULL DEFAULT 0,
    branch_id        UUID,
    description      TEXT,
    CONSTRAINT pk_journal_lines PRIMARY KEY (id),
    CONSTRAINT fk_journal_lines_entry FOREIGN KEY (journal_entry_id) REFERENCES journal_entries (id) ON DELETE CASCADE,
    CONSTRAINT fk_journal_lines_account FOREIGN KEY (account_id) REFERENCES accounts (id) ON DELETE RESTRICT,
    CONSTRAINT fk_journal_lines_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT ck_journal_lines_amounts CHECK (debit >= 0 AND credit >= 0 AND (debit = 0) <> (credit = 0))
);
CREATE INDEX ix_journal_lines_entry ON journal_lines (journal_entry_id);
CREATE INDEX ix_journal_lines_account ON journal_lines (account_id);
COMMENT ON TABLE  journal_lines IS 'Debit/credit lines: exactly one side non-zero per line.';
COMMENT ON COLUMN journal_lines.branch_id IS 'NEW. Cost-centre for branch-wise P&L.';

-- expense_categories
CREATE TABLE expense_categories (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    name        VARCHAR(100) NOT NULL,
    description TEXT,
    account_id  UUID,
    is_active   BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_expense_categories PRIMARY KEY (id),
    CONSTRAINT uq_expense_categories_name UNIQUE (name),
    CONSTRAINT fk_expense_categories_account FOREIGN KEY (account_id) REFERENCES accounts (id) ON DELETE SET NULL
);
COMMENT ON TABLE expense_categories IS 'Expense heads mapped to expense accounts.';

-- expenses
CREATE TABLE expenses (
    id              UUID          NOT NULL DEFAULT gen_random_uuid(),
    expense_number  VARCHAR(30)   NOT NULL,
    category_id     UUID          NOT NULL,
    branch_id       UUID          NOT NULL,
    amount          NUMERIC(12,2) NOT NULL,
    expense_date    DATE          NOT NULL,
    payment_method  VARCHAR(20)   NOT NULL,
    description     TEXT          NOT NULL,
    attachment_path TEXT,
    recorded_by     UUID          NOT NULL,
    approved_by     UUID,
    status          VARCHAR(20)   NOT NULL DEFAULT 'pending',
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_expenses PRIMARY KEY (id),
    CONSTRAINT uq_expenses_number UNIQUE (expense_number),
    CONSTRAINT fk_expenses_category FOREIGN KEY (category_id) REFERENCES expense_categories (id) ON DELETE RESTRICT,
    CONSTRAINT fk_expenses_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_expenses_recorded_by FOREIGN KEY (recorded_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_expenses_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_expenses_amount CHECK (amount > 0),
    CONSTRAINT ck_expenses_method CHECK (payment_method IN ('cash','bank_transfer','cheque','card','online')),
    CONSTRAINT ck_expenses_status CHECK (status IN ('pending','approved','rejected','paid','cancelled')),
    CONSTRAINT ck_expenses_approval CHECK (status NOT IN ('approved','paid') OR approved_by IS NOT NULL)
);
CREATE INDEX ix_expenses_branch_date ON expenses (branch_id, expense_date);
CREATE INDEX ix_expenses_category ON expenses (category_id);
COMMENT ON TABLE expenses IS 'School expenditures with approval workflow.';

-- transactions
CREATE TABLE transactions (
    id                 UUID          NOT NULL DEFAULT gen_random_uuid(),
    transaction_number VARCHAR(30)   NOT NULL,
    transaction_type   VARCHAR(20)   NOT NULL,
    source_type        VARCHAR(40)   NOT NULL,
    source_id          UUID          NOT NULL,
    amount             NUMERIC(14,2) NOT NULL,
    transaction_date   DATE          NOT NULL,
    journal_entry_id   UUID,
    status             VARCHAR(20)   NOT NULL DEFAULT 'recorded',
    created_at         TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_transactions PRIMARY KEY (id),
    CONSTRAINT uq_transactions_number UNIQUE (transaction_number),
    CONSTRAINT uq_transactions_source UNIQUE (source_type, source_id, transaction_type),
    CONSTRAINT fk_transactions_journal FOREIGN KEY (journal_entry_id) REFERENCES journal_entries (id) ON DELETE RESTRICT,
    CONSTRAINT ck_transactions_type CHECK (transaction_type IN ('fee_collection','fee_refund','expense','payroll','adjustment','other_income','transfer')),
    CONSTRAINT ck_transactions_amount CHECK (amount > 0),
    CONSTRAINT ck_transactions_status CHECK (status IN ('recorded','posted','reversed'))
);
CREATE INDEX ix_transactions_date ON transactions (transaction_date, transaction_type);
COMMENT ON TABLE  transactions IS 'Cash-book style index of every money movement, linked to its journal entry. UNIQUE(source) prevents double posting.';
COMMENT ON COLUMN transactions.journal_entry_id IS 'Nullable (changed): recorded first, linked when the journal entry is posted.';

-- ############################################################################
-- 15. HR AND PAYROLL
-- ############################################################################

-- 15.1 salaries  (MERGES 8.9 employee_salary_history; replaces employees.basic_salary)
CREATE TABLE salaries (
    id             UUID          NOT NULL DEFAULT gen_random_uuid(),
    employee_id    UUID          NOT NULL,
    basic_salary   NUMERIC(12,2) NOT NULL,
    allowances     NUMERIC(12,2) NOT NULL DEFAULT 0,
    deductions     NUMERIC(12,2) NOT NULL DEFAULT 0,
    effective_from DATE          NOT NULL,
    effective_to   DATE,
    reason         TEXT,
    changed_by     UUID,
    created_at     TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_salaries PRIMARY KEY (id),
    CONSTRAINT uq_salaries UNIQUE (employee_id, effective_from),
    CONSTRAINT fk_salaries_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE RESTRICT,
    CONSTRAINT fk_salaries_changed_by FOREIGN KEY (changed_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_salaries_amounts CHECK (basic_salary >= 0 AND allowances >= 0 AND deductions >= 0),
    CONSTRAINT ck_salaries_dates CHECK (effective_to IS NULL OR effective_to >= effective_from)
);
CREATE UNIQUE INDEX uq_salaries_open ON salaries (employee_id) WHERE effective_to IS NULL;
COMMENT ON TABLE salaries IS 'Effective-dated salary per employee = salary history. Overlap rejected by trigger. Views employee_salary_history / current_salaries expose the former shapes.';

-- 15.7 salary_components
CREATE TABLE salary_components (
    id               UUID          NOT NULL DEFAULT gen_random_uuid(),
    name             VARCHAR(100)  NOT NULL,
    component_type   VARCHAR(10)   NOT NULL,
    calculation_type VARCHAR(20)   NOT NULL,
    default_amount   NUMERIC(12,2) NOT NULL DEFAULT 0,
    is_taxable       BOOLEAN       NOT NULL DEFAULT TRUE,
    is_active        BOOLEAN       NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_salary_components PRIMARY KEY (id),
    CONSTRAINT uq_salary_components_name UNIQUE (name),
    CONSTRAINT ck_salary_components_type CHECK (component_type IN ('allowance','deduction')),
    CONSTRAINT ck_salary_components_calc CHECK (calculation_type IN ('fixed','percentage_of_basic','per_day','manual')),
    CONSTRAINT ck_salary_components_amount CHECK (default_amount >= 0)
);
COMMENT ON TABLE salary_components IS 'Allowance/deduction catalogue (House Rent, Medical, EOBI, Income Tax ...).';

-- 15.8 salary_items
CREATE TABLE salary_items (
    id                  UUID          NOT NULL DEFAULT gen_random_uuid(),
    employee_id         UUID          NOT NULL,
    salary_component_id UUID          NOT NULL,
    amount              NUMERIC(12,2) NOT NULL,
    effective_from      DATE          NOT NULL,
    effective_to        DATE,
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_salary_items PRIMARY KEY (id),
    CONSTRAINT uq_salary_items UNIQUE (employee_id, salary_component_id, effective_from),
    CONSTRAINT fk_salary_items_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE CASCADE,
    CONSTRAINT fk_salary_items_component FOREIGN KEY (salary_component_id) REFERENCES salary_components (id) ON DELETE RESTRICT,
    CONSTRAINT ck_salary_items_amount CHECK (amount >= 0),
    CONSTRAINT ck_salary_items_dates CHECK (effective_to IS NULL OR effective_to >= effective_from)
);
CREATE INDEX ix_salary_items_component ON salary_items (salary_component_id);
COMMENT ON TABLE salary_items IS 'Component amounts per employee over time (detail behind salaries totals).';

-- 15.2 payroll_runs
CREATE TABLE payroll_runs (
    id            UUID        NOT NULL DEFAULT gen_random_uuid(),
    payroll_month SMALLINT    NOT NULL,
    payroll_year  SMALLINT    NOT NULL,
    branch_id     UUID,
    start_date    DATE        NOT NULL,
    end_date      DATE        NOT NULL,
    status        VARCHAR(20) NOT NULL DEFAULT 'draft',
    generated_by  UUID        NOT NULL,
    approved_by   UUID,
    approved_at   TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_payroll_runs PRIMARY KEY (id),
    CONSTRAINT uq_payroll_runs UNIQUE NULLS NOT DISTINCT (payroll_year, payroll_month, branch_id),
    CONSTRAINT fk_payroll_runs_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_payroll_runs_generated_by FOREIGN KEY (generated_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT fk_payroll_runs_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_payroll_runs_month CHECK (payroll_month BETWEEN 1 AND 12),
    CONSTRAINT ck_payroll_runs_year CHECK (payroll_year BETWEEN 2000 AND 2100),
    CONSTRAINT ck_payroll_runs_dates CHECK (end_date >= start_date),
    CONSTRAINT ck_payroll_runs_status CHECK (status IN ('draft','processing','pending_approval','approved','paid','cancelled')),
    CONSTRAINT ck_payroll_runs_approval CHECK (status NOT IN ('approved','paid') OR approved_by IS NOT NULL)
);
COMMENT ON TABLE payroll_runs IS 'Monthly payroll batch, school-wide (branch_id NULL) or per branch.';

-- 15.3 payslips
CREATE TABLE payslips (
    id             UUID          NOT NULL DEFAULT gen_random_uuid(),
    payroll_run_id UUID          NOT NULL,
    employee_id    UUID          NOT NULL,
    basic_salary   NUMERIC(12,2) NOT NULL,
    allowances     NUMERIC(12,2) NOT NULL DEFAULT 0,
    overtime       NUMERIC(12,2) NOT NULL DEFAULT 0,
    deductions     NUMERIC(12,2) NOT NULL DEFAULT 0,
    net_salary     NUMERIC(12,2) GENERATED ALWAYS AS (basic_salary + allowances + overtime - deductions) STORED,
    payment_status VARCHAR(20)   NOT NULL DEFAULT 'unpaid',
    created_at     TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_payslips PRIMARY KEY (id),
    CONSTRAINT uq_payslips UNIQUE (payroll_run_id, employee_id),
    CONSTRAINT fk_payslips_run FOREIGN KEY (payroll_run_id) REFERENCES payroll_runs (id) ON DELETE CASCADE,
    CONSTRAINT fk_payslips_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE RESTRICT,
    CONSTRAINT ck_payslips_amounts CHECK (basic_salary >= 0 AND allowances >= 0 AND overtime >= 0 AND deductions >= 0),
    CONSTRAINT ck_payslips_status CHECK (payment_status IN ('unpaid','partially_paid','paid','on_hold'))
);
CREATE INDEX ix_payslips_employee ON payslips (employee_id);
COMMENT ON TABLE  payslips IS 'Payslip line per employee per run. Amounts are a snapshot; adjustments are folded into allowances/deductions/overtime.';
COMMENT ON COLUMN payslips.net_salary IS 'Generated: basic + allowances + overtime - deductions.';

-- 15.4 payslip_adjustments
CREATE TABLE payslip_adjustments (
    id              UUID          NOT NULL DEFAULT gen_random_uuid(),
    payslip_id UUID          NOT NULL,
    adjustment_type VARCHAR(20)   NOT NULL,
    amount          NUMERIC(12,2) NOT NULL,
    description     TEXT          NOT NULL,
    created_by      UUID,
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_payslip_adjustments PRIMARY KEY (id),
    CONSTRAINT fk_payslip_adjustments_item FOREIGN KEY (payslip_id) REFERENCES payslips (id) ON DELETE CASCADE,
    CONSTRAINT fk_payslip_adjustments_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_payslip_adjustments_type CHECK (adjustment_type IN ('bonus','arrears','overtime','advance_recovery','loan_recovery','leave_deduction','tax','other_addition','other_deduction')),
    CONSTRAINT ck_payslip_adjustments_amount CHECK (amount > 0)
);
CREATE INDEX ix_payslip_adjustments_item ON payslip_adjustments (payslip_id);
COMMENT ON TABLE payslip_adjustments IS 'Itemised one-off changes on a payslip.';

-- 15.5 salary_payments
CREATE TABLE salary_payments (
    id              UUID          NOT NULL DEFAULT gen_random_uuid(),
    payslip_id UUID          NOT NULL,
    amount          NUMERIC(12,2) NOT NULL,
    payment_date    DATE          NOT NULL,
    payment_method  VARCHAR(20)   NOT NULL,
    reference       VARCHAR(100),
    paid_by         UUID          NOT NULL,
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_salary_payments PRIMARY KEY (id),
    CONSTRAINT fk_salary_payments_item FOREIGN KEY (payslip_id) REFERENCES payslips (id) ON DELETE RESTRICT,
    CONSTRAINT fk_salary_payments_paid_by FOREIGN KEY (paid_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_salary_payments_amount CHECK (amount > 0),
    CONSTRAINT ck_salary_payments_method CHECK (payment_method IN ('cash','bank_transfer','cheque','online'))
);
CREATE INDEX ix_salary_payments_item ON salary_payments (payslip_id);
COMMENT ON TABLE salary_payments IS 'Salary disbursements (1:N per payroll item to allow split payments).';

-- 15.6 leave_balances
CREATE TABLE leave_balances (
    id                        UUID         NOT NULL DEFAULT gen_random_uuid(),
    employee_id               UUID         NOT NULL,
    leave_type_id             UUID         NOT NULL,
    academic_or_calendar_year SMALLINT     NOT NULL,
    allocated_days            NUMERIC(5,1) NOT NULL DEFAULT 0,
    used_days                 NUMERIC(5,1) NOT NULL DEFAULT 0,
    remaining_days            NUMERIC(5,1) GENERATED ALWAYS AS (allocated_days - used_days) STORED,
    updated_at                TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_leave_balances PRIMARY KEY (id),
    CONSTRAINT uq_leave_balances UNIQUE (employee_id, leave_type_id, academic_or_calendar_year),
    CONSTRAINT fk_leave_balances_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE CASCADE,
    CONSTRAINT fk_leave_balances_type FOREIGN KEY (leave_type_id) REFERENCES leave_types (id) ON DELETE RESTRICT,
    CONSTRAINT ck_leave_balances_days CHECK (allocated_days >= 0 AND used_days >= 0)
);
COMMENT ON TABLE  leave_balances IS 'Leave entitlement and usage per employee/type/year.';
COMMENT ON COLUMN leave_balances.remaining_days IS 'Generated: allocated_days - used_days (may go negative for unpaid excess).';

-- 15.9 payslip_files
CREATE TABLE payslip_files (
    id              UUID        NOT NULL DEFAULT gen_random_uuid(),
    payslip_id UUID        NOT NULL,
    document_type   VARCHAR(30) NOT NULL,
    file_path       TEXT        NOT NULL,
    generated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_payslip_files PRIMARY KEY (id),
    CONSTRAINT uq_payslip_files UNIQUE (payslip_id, document_type),
    CONSTRAINT fk_payslip_files_item FOREIGN KEY (payslip_id) REFERENCES payslips (id) ON DELETE CASCADE,
    CONSTRAINT ck_payslip_files_type CHECK (document_type IN ('payslip','bank_advice','tax_certificate','other'))
);
COMMENT ON TABLE payslip_files IS 'Generated payslips and related PDFs.';

-- ############################################################################
-- 16. COMMUNICATION AND NOTIFICATIONS
-- ############################################################################

-- 16.1 announcements
CREATE TABLE announcements (
    id                  UUID         NOT NULL DEFAULT gen_random_uuid(),
    title               VARCHAR(200) NOT NULL,
    message             TEXT         NOT NULL,
    announcement_type   VARCHAR(20)  NOT NULL DEFAULT 'general',
    target_audience     VARCHAR(20)  NOT NULL,
    target_filter       JSONB        NOT NULL DEFAULT '{}'::jsonb,
    branch_id           UUID,
    session_id UUID,
    publish_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    expires_at          TIMESTAMPTZ,
    created_by          UUID         NOT NULL,
    status              VARCHAR(20)  NOT NULL DEFAULT 'draft',
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_announcements PRIMARY KEY (id),
    CONSTRAINT fk_announcements_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE CASCADE,
    CONSTRAINT fk_announcements_session FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE SET NULL,
    CONSTRAINT fk_announcements_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_announcements_type CHECK (announcement_type IN ('general','academic','event','holiday','emergency','fee','exam')),
    CONSTRAINT ck_announcements_audience CHECK (target_audience IN ('everyone','staff','teachers','parents','class','section','custom')),
    CONSTRAINT ck_announcements_status CHECK (status IN ('draft','scheduled','published','expired','cancelled')),
    CONSTRAINT ck_announcements_dates CHECK (expires_at IS NULL OR expires_at > publish_at)
);
CREATE INDEX ix_announcements_publish ON announcements (status, publish_at DESC);
COMMENT ON TABLE  announcements IS 'School notices. Recipients are materialised into announcement_recipients at publish time.';
COMMENT ON COLUMN announcements.target_filter IS 'NEW. e.g. {"class_ids":[...]} / {"section_ids":[...]} for class/section/custom audiences.';

-- 16.2 announcement_recipients
CREATE TABLE announcement_recipients (
    id              UUID        NOT NULL DEFAULT gen_random_uuid(),
    announcement_id UUID        NOT NULL,
    user_id         UUID        NOT NULL,
    read_at         TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_announcement_recipients PRIMARY KEY (id),
    CONSTRAINT uq_announcement_recipients UNIQUE (announcement_id, user_id),
    CONSTRAINT fk_announcement_recipients_announcement FOREIGN KEY (announcement_id) REFERENCES announcements (id) ON DELETE CASCADE,
    CONSTRAINT fk_announcement_recipients_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
);
CREATE INDEX ix_announcement_recipients_user ON announcement_recipients (user_id, read_at);
COMMENT ON TABLE announcement_recipients IS 'Per-user delivery and read receipt of an announcement.';

-- 16.3 notifications
CREATE TABLE notifications (
    id                UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id           UUID         NOT NULL,
    title             VARCHAR(200) NOT NULL,
    body              TEXT         NOT NULL,
    notification_type VARCHAR(50)  NOT NULL,
    reference_type    VARCHAR(60),
    reference_id      UUID,
    read_at           TIMESTAMPTZ,
    created_at        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_notifications PRIMARY KEY (id),
    CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
);
CREATE INDEX ix_notifications_user ON notifications (user_id, created_at DESC);
CREATE INDEX ix_notifications_unread ON notifications (user_id) WHERE read_at IS NULL;
COMMENT ON TABLE notifications IS 'In-app notification inbox per user (high volume; prune via retention_rules).';

-- 16.4 notification_templates
CREATE TABLE notification_templates (
    id             UUID         NOT NULL DEFAULT gen_random_uuid(),
    template_key   VARCHAR(100) NOT NULL,
    channel        VARCHAR(10)  NOT NULL,
    language       VARCHAR(10)  NOT NULL DEFAULT 'en',
    title_template VARCHAR(255),
    body_template  TEXT         NOT NULL,
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_notification_templates PRIMARY KEY (id),
    CONSTRAINT uq_notification_templates UNIQUE (template_key, channel, language),
    CONSTRAINT ck_notification_templates_channel CHECK (channel IN ('in_app','push','sms','whatsapp','email'))
);
COMMENT ON TABLE notification_templates IS 'Message templates per event, channel and language (en, ur ...).';

-- 16.5 notification_preferences
CREATE TABLE notification_preferences (
    id         UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id    UUID         NOT NULL,
    event_key  VARCHAR(100) NOT NULL,
    channel    VARCHAR(10)  NOT NULL,
    is_enabled BOOLEAN      NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_notification_preferences PRIMARY KEY (id),
    CONSTRAINT uq_notification_preferences UNIQUE (user_id, event_key, channel),
    CONSTRAINT fk_notification_preferences_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT ck_notification_preferences_channel CHECK (channel IN ('in_app','push','sms','whatsapp','email'))
);
COMMENT ON TABLE notification_preferences IS 'Per-user opt-in/out per event and channel.';

-- 16.6 delivery_logs
CREATE TABLE delivery_logs (
    id                 UUID         NOT NULL DEFAULT gen_random_uuid(),
    notification_id    UUID,
    user_id            UUID         NOT NULL,
    channel            VARCHAR(10)  NOT NULL,
    provider           VARCHAR(50)  NOT NULL,
    provider_reference VARCHAR(150),
    status             VARCHAR(20)  NOT NULL DEFAULT 'queued',
    sent_at            TIMESTAMPTZ,
    error_message      TEXT,
    created_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_delivery_logs PRIMARY KEY (id),
    CONSTRAINT fk_delivery_logs_notification FOREIGN KEY (notification_id) REFERENCES notifications (id) ON DELETE SET NULL,
    CONSTRAINT fk_delivery_logs_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT ck_delivery_logs_channel CHECK (channel IN ('push','sms','whatsapp','email')),
    CONSTRAINT ck_delivery_logs_status CHECK (status IN ('queued','sent','delivered','failed','bounced'))
);
CREATE INDEX ix_delivery_logs_user ON delivery_logs (user_id, created_at DESC);
CREATE INDEX ix_delivery_logs_notification ON delivery_logs (notification_id);
COMMENT ON TABLE delivery_logs IS 'External delivery attempts (SMS/WhatsApp/e-mail/push) with provider status.';

-- 16.7 conversations
CREATE TABLE conversations (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    subject     VARCHAR(200),
    thread_type VARCHAR(20)  NOT NULL DEFAULT 'direct',
    student_id  UUID,
    created_by  UUID         NOT NULL,
    status      VARCHAR(20)  NOT NULL DEFAULT 'open',
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_conversations PRIMARY KEY (id),
    CONSTRAINT fk_conversations_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE SET NULL,
    CONSTRAINT fk_conversations_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_conversations_type CHECK (thread_type IN ('direct','group','parent_teacher','class','support')),
    CONSTRAINT ck_conversations_status CHECK (status IN ('open','closed','archived'))
);
COMMENT ON TABLE  conversations IS 'Conversations (parent<->teacher, staff groups ...).';
COMMENT ON COLUMN conversations.student_id IS 'NEW. The child a parent-teacher thread is about (for access checks and context).';

-- 16.8 conversation_members
CREATE TABLE conversation_members (
    id           UUID        NOT NULL DEFAULT gen_random_uuid(),
    conversation_id    UUID        NOT NULL,
    user_id      UUID        NOT NULL,
    joined_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    left_at      TIMESTAMPTZ,
    last_read_at TIMESTAMPTZ,
    is_muted     BOOLEAN     NOT NULL DEFAULT FALSE,
    CONSTRAINT pk_conversation_members PRIMARY KEY (id),
    CONSTRAINT uq_conversation_members UNIQUE (conversation_id, user_id),
    CONSTRAINT fk_conversation_members_thread FOREIGN KEY (conversation_id) REFERENCES conversations (id) ON DELETE CASCADE,
    CONSTRAINT fk_conversation_members_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
);
CREATE INDEX ix_conversation_members_user ON conversation_members (user_id);
COMMENT ON TABLE conversation_members IS 'Junction users <-> conversations (M:N).';

-- 16.9 messages
CREATE TABLE messages (
    id              UUID        NOT NULL DEFAULT gen_random_uuid(),
    conversation_id       UUID        NOT NULL,
    sender_id       UUID        NOT NULL,
    message         TEXT        NOT NULL,
    attachment_path TEXT,
    sent_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    edited_at       TIMESTAMPTZ,
    deleted_at      TIMESTAMPTZ,
    CONSTRAINT pk_messages PRIMARY KEY (id),
    CONSTRAINT fk_messages_thread FOREIGN KEY (conversation_id) REFERENCES conversations (id) ON DELETE CASCADE,
    CONSTRAINT fk_messages_sender FOREIGN KEY (sender_id) REFERENCES users (id) ON DELETE RESTRICT
);
CREATE INDEX ix_messages_thread ON messages (conversation_id, sent_at DESC);
COMMENT ON TABLE messages IS 'Messages inside a thread. Sender must be a participant (application + trigger check).';

-- ############################################################################
-- 17. PARENT / TEACHER APP SUPPORT
-- ############################################################################

-- 17.3 leave_requests
CREATE TABLE leave_requests (
    id             UUID        NOT NULL DEFAULT gen_random_uuid(),
    student_id     UUID        NOT NULL,
    parent_id      UUID        NOT NULL,
    start_date     DATE        NOT NULL,
    end_date       DATE        NOT NULL,
    reason         TEXT        NOT NULL,
    status         VARCHAR(20) NOT NULL DEFAULT 'pending',
    reviewed_by    UUID,
    reviewed_at    TIMESTAMPTZ,
    review_remarks TEXT,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_leave_requests PRIMARY KEY (id),
    CONSTRAINT fk_leave_requests_guardian FOREIGN KEY (student_id, parent_id) REFERENCES guardians (student_id, parent_id) ON DELETE CASCADE,
    CONSTRAINT fk_leave_requests_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE,
    CONSTRAINT fk_leave_requests_parent FOREIGN KEY (parent_id) REFERENCES parents (id) ON DELETE CASCADE,
    CONSTRAINT fk_leave_requests_reviewed_by FOREIGN KEY (reviewed_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_leave_requests_dates CHECK (end_date >= start_date),
    CONSTRAINT ck_leave_requests_status CHECK (status IN ('pending','approved','rejected','cancelled'))
);
CREATE INDEX ix_leave_requests_student ON leave_requests (student_id, start_date);
CREATE INDEX ix_leave_requests_pending ON leave_requests (status) WHERE status = 'pending';
COMMENT ON TABLE leave_requests IS 'Student leave requested by a parent. Composite FK to guardians guarantees the parent is a guardian of that student.';

-- 17.5 user_preferences
CREATE TABLE user_preferences (
    id                    UUID        NOT NULL DEFAULT gen_random_uuid(),
    user_id               UUID        NOT NULL,
    app_type              VARCHAR(10) NOT NULL,
    language              VARCHAR(10) NOT NULL DEFAULT 'en',
    theme                 VARCHAR(10) NOT NULL DEFAULT 'system',
    notification_settings JSONB       NOT NULL DEFAULT '{}'::jsonb,
    preferences           JSONB       NOT NULL DEFAULT '{}'::jsonb,
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_user_preferences PRIMARY KEY (id),
    CONSTRAINT uq_user_preferences UNIQUE (user_id, app_type),
    CONSTRAINT fk_user_preferences_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT ck_user_preferences_app CHECK (app_type IN ('admin','teacher','parent')),
    CONSTRAINT ck_user_preferences_theme CHECK (theme IN ('light','dark','system'))
);
COMMENT ON TABLE user_preferences IS 'Per-user, per-app UI preferences.';

-- ############################################################################
-- 18. LIBRARY
-- ############################################################################

CREATE TABLE book_categories (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    name        VARCHAR(100) NOT NULL,
    description TEXT,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_book_categories PRIMARY KEY (id),
    CONSTRAINT uq_book_categories_name UNIQUE (name)
);
COMMENT ON TABLE book_categories IS 'Library classification.';

CREATE TABLE books (
    id               UUID         NOT NULL DEFAULT gen_random_uuid(),
    isbn             VARCHAR(17),
    title            VARCHAR(255) NOT NULL,
    author           VARCHAR(255),
    publisher        VARCHAR(150),
    category_id      UUID,
    edition          VARCHAR(30),
    publication_year SMALLINT,
    language         VARCHAR(20),
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_books PRIMARY KEY (id),
    CONSTRAINT fk_books_category FOREIGN KEY (category_id) REFERENCES book_categories (id) ON DELETE SET NULL,
    CONSTRAINT ck_books_isbn CHECK (isbn IS NULL OR isbn ~ '^[0-9-]{10,17}X?$'),
    CONSTRAINT ck_books_year CHECK (publication_year IS NULL OR publication_year BETWEEN 1400 AND 2100)
);
CREATE UNIQUE INDEX uq_books_isbn ON books (isbn) WHERE isbn IS NOT NULL;
CREATE INDEX ix_books_title ON books (lower(title));
CREATE INDEX ix_books_category ON books (category_id);
COMMENT ON TABLE books IS 'Bibliographic titles (a title has many physical copies).';

CREATE TABLE book_copies (
    id               UUID        NOT NULL DEFAULT gen_random_uuid(),
    book_id          UUID        NOT NULL,
    accession_number VARCHAR(30) NOT NULL,
    branch_id        UUID        NOT NULL,
    status           VARCHAR(20) NOT NULL DEFAULT 'available',
    acquired_date    DATE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_book_copies PRIMARY KEY (id),
    CONSTRAINT uq_book_copies_accession UNIQUE (accession_number),
    CONSTRAINT fk_book_copies_book FOREIGN KEY (book_id) REFERENCES books (id) ON DELETE RESTRICT,
    CONSTRAINT fk_book_copies_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT ck_book_copies_status CHECK (status IN ('available','issued','reserved','lost','damaged','withdrawn'))
);
CREATE INDEX ix_book_copies_book ON book_copies (book_id, status);
COMMENT ON TABLE book_copies IS 'Physical copies identified by accession number.';

CREATE TABLE book_loans (
    id           UUID        NOT NULL DEFAULT gen_random_uuid(),
    book_copy_id UUID        NOT NULL,
    student_id   UUID,
    employee_id  UUID,
    issued_by    UUID        NOT NULL,
    issue_date   DATE        NOT NULL DEFAULT CURRENT_DATE,
    due_date     DATE        NOT NULL,
    status       VARCHAR(20) NOT NULL DEFAULT 'issued',
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_book_loans PRIMARY KEY (id),
    CONSTRAINT fk_book_loans_copy FOREIGN KEY (book_copy_id) REFERENCES book_copies (id) ON DELETE RESTRICT,
    CONSTRAINT fk_book_loans_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE RESTRICT,
    CONSTRAINT fk_book_loans_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE RESTRICT,
    CONSTRAINT fk_book_loans_issued_by FOREIGN KEY (issued_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_book_loans_borrower CHECK (num_nonnulls(student_id, employee_id) = 1),
    CONSTRAINT ck_book_loans_dates CHECK (due_date >= issue_date),
    CONSTRAINT ck_book_loans_status CHECK (status IN ('issued','returned','lost','overdue'))
);
CREATE UNIQUE INDEX uq_book_loans_open_copy ON book_loans (book_copy_id) WHERE status IN ('issued','overdue');
CREATE INDEX ix_book_loans_student ON book_loans (student_id) WHERE student_id IS NOT NULL;
CREATE INDEX ix_book_loans_employee ON book_loans (employee_id) WHERE employee_id IS NOT NULL;
COMMENT ON TABLE book_loans IS 'Loans to exactly one borrower (student XOR employee). One open loan per copy.';

CREATE TABLE book_returns (
    id            UUID          NOT NULL DEFAULT gen_random_uuid(),
    book_loan_id UUID          NOT NULL,
    returned_by   UUID          NOT NULL,
    return_date   DATE          NOT NULL DEFAULT CURRENT_DATE,
    condition     VARCHAR(20)   NOT NULL DEFAULT 'good',
    fine_amount   NUMERIC(12,2) NOT NULL DEFAULT 0,
    created_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_book_returns PRIMARY KEY (id),
    CONSTRAINT uq_book_returns_issue UNIQUE (book_loan_id),
    CONSTRAINT fk_book_returns_issue FOREIGN KEY (book_loan_id) REFERENCES book_loans (id) ON DELETE RESTRICT,
    CONSTRAINT fk_book_returns_returned_by FOREIGN KEY (returned_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_book_returns_condition CHECK (condition IN ('good','fair','damaged','lost')),
    CONSTRAINT ck_book_returns_fine CHECK (fine_amount >= 0)
);
COMMENT ON TABLE  book_returns IS 'Return of a loan (1:0..1).';
COMMENT ON COLUMN book_returns.returned_by IS 'Staff user who received the book (interpreted from spec "returned_by").';

-- ############################################################################
-- 19. TRANSPORT
-- ############################################################################

CREATE TABLE vehicles (
    id                  UUID        NOT NULL DEFAULT gen_random_uuid(),
    branch_id           UUID        NOT NULL,
    registration_number VARCHAR(20) NOT NULL,
    vehicle_type        VARCHAR(20) NOT NULL,
    capacity            SMALLINT    NOT NULL,
    model               VARCHAR(100),
    status              VARCHAR(20) NOT NULL DEFAULT 'active',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_vehicles PRIMARY KEY (id),
    CONSTRAINT uq_vehicles_registration UNIQUE (registration_number),
    CONSTRAINT fk_vehicles_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT ck_vehicles_type CHECK (vehicle_type IN ('bus','coaster','van','car','other')),
    CONSTRAINT ck_vehicles_capacity CHECK (capacity > 0),
    CONSTRAINT ck_vehicles_status CHECK (status IN ('active','maintenance','inactive','retired'))
);
COMMENT ON TABLE vehicles IS 'School transport fleet per branch.';

CREATE TABLE drivers (
    id             UUID        NOT NULL DEFAULT gen_random_uuid(),
    employee_id    UUID        NOT NULL,
    license_number VARCHAR(30) NOT NULL,
    license_expiry DATE        NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_drivers PRIMARY KEY (id),
    CONSTRAINT uq_drivers_employee UNIQUE (employee_id),
    CONSTRAINT uq_drivers_license UNIQUE (license_number),
    CONSTRAINT fk_drivers_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE RESTRICT
);
CREATE INDEX ix_drivers_license_expiry ON drivers (license_expiry);
COMMENT ON TABLE drivers IS 'Driver details of an employee (1:0..1).';

CREATE TABLE routes (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    branch_id   UUID         NOT NULL,
    route_name  VARCHAR(100) NOT NULL,
    description TEXT,
    status      VARCHAR(20)  NOT NULL DEFAULT 'active',
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_routes PRIMARY KEY (id),
    CONSTRAINT uq_routes_name UNIQUE (branch_id, route_name),
    CONSTRAINT fk_routes_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT ck_routes_status CHECK (status IN ('active','inactive'))
);
COMMENT ON TABLE routes IS 'Bus routes.';

CREATE TABLE route_stops (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    route_id    UUID         NOT NULL,
    stop_name   VARCHAR(150) NOT NULL,
    latitude    NUMERIC(9,6),
    longitude   NUMERIC(9,6),
    sequence    SMALLINT     NOT NULL,
    pickup_time TIME,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_route_stops PRIMARY KEY (id),
    CONSTRAINT uq_route_stops_sequence UNIQUE (route_id, sequence),
    CONSTRAINT uq_route_stops_id_route UNIQUE (id, route_id),
    CONSTRAINT fk_route_stops_route FOREIGN KEY (route_id) REFERENCES routes (id) ON DELETE CASCADE,
    CONSTRAINT ck_route_stops_coords CHECK ((latitude IS NULL OR latitude BETWEEN -90 AND 90) AND (longitude IS NULL OR longitude BETWEEN -180 AND 180))
);
COMMENT ON TABLE route_stops IS 'Ordered stops of a route.';

CREATE TABLE student_transport (
    id              UUID        NOT NULL DEFAULT gen_random_uuid(),
    student_id      UUID        NOT NULL,
    route_id        UUID        NOT NULL,
    pickup_stop_id  UUID        NOT NULL,
    dropoff_stop_id UUID        NOT NULL,
    vehicle_id      UUID,
    start_date      DATE        NOT NULL,
    end_date        DATE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_student_transport PRIMARY KEY (id),
    CONSTRAINT fk_student_transport_student FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE,
    CONSTRAINT fk_student_transport_route FOREIGN KEY (route_id) REFERENCES routes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_student_transport_pickup FOREIGN KEY (pickup_stop_id, route_id) REFERENCES route_stops (id, route_id) ON DELETE RESTRICT,
    CONSTRAINT fk_student_transport_dropoff FOREIGN KEY (dropoff_stop_id, route_id) REFERENCES route_stops (id, route_id) ON DELETE RESTRICT,
    CONSTRAINT fk_student_transport_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (id) ON DELETE SET NULL,
    CONSTRAINT ck_student_transport_dates CHECK (end_date IS NULL OR end_date >= start_date)
);
CREATE UNIQUE INDEX uq_student_transport_open ON student_transport (student_id) WHERE end_date IS NULL;
CREATE INDEX ix_student_transport_route ON student_transport (route_id);
CREATE INDEX ix_student_transport_vehicle ON student_transport (vehicle_id);
COMMENT ON TABLE student_transport IS 'Student transport subscriptions over time. Stops must belong to the route (composite FKs).';

CREATE TABLE vehicle_maintenance (
    id               UUID          NOT NULL DEFAULT gen_random_uuid(),
    vehicle_id       UUID          NOT NULL,
    maintenance_date DATE          NOT NULL,
    description      TEXT          NOT NULL,
    amount           NUMERIC(12,2) NOT NULL DEFAULT 0,
    status           VARCHAR(20)   NOT NULL DEFAULT 'scheduled',
    expense_id       UUID,
    created_at       TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_vehicle_maintenance PRIMARY KEY (id),
    CONSTRAINT fk_vehicle_maintenance_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (id) ON DELETE CASCADE,
    CONSTRAINT fk_vehicle_maintenance_expense FOREIGN KEY (expense_id) REFERENCES expenses (id) ON DELETE SET NULL,
    CONSTRAINT ck_vehicle_maintenance_amount CHECK (amount >= 0),
    CONSTRAINT ck_vehicle_maintenance_status CHECK (status IN ('scheduled','in_progress','completed','cancelled'))
);
CREATE INDEX ix_vehicle_maintenance_vehicle ON vehicle_maintenance (vehicle_id, maintenance_date DESC);
COMMENT ON TABLE  vehicle_maintenance IS 'Service/repair history per vehicle.';
COMMENT ON COLUMN vehicle_maintenance.expense_id IS 'NEW. Links the cost to the accounting expense.';

CREATE TABLE gps_logs (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    vehicle_id  UUID         NOT NULL,
    latitude    NUMERIC(9,6) NOT NULL,
    longitude   NUMERIC(9,6) NOT NULL,
    speed_kmh   NUMERIC(5,1),
    recorded_at TIMESTAMPTZ  NOT NULL,
    CONSTRAINT pk_gps_logs PRIMARY KEY (id),
    CONSTRAINT fk_gps_logs_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (id) ON DELETE CASCADE,
    CONSTRAINT ck_gps_logs_coords CHECK (latitude BETWEEN -90 AND 90 AND longitude BETWEEN -180 AND 180)
);
CREATE INDEX ix_gps_logs_vehicle ON gps_logs (vehicle_id, recorded_at DESC);
COMMENT ON TABLE gps_logs IS 'GPS pings - very high volume. Candidate for monthly range partitioning on recorded_at and short retention.';

-- ############################################################################
-- 20. INVENTORY AND PROCUREMENT
-- ############################################################################

CREATE TABLE item_categories (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    name        VARCHAR(100) NOT NULL,
    description TEXT,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_item_categories PRIMARY KEY (id),
    CONSTRAINT uq_item_categories_name UNIQUE (name)
);
COMMENT ON TABLE item_categories IS 'Categories for consumables and fixed assets.';

CREATE TABLE items (
    id            UUID          NOT NULL DEFAULT gen_random_uuid(),
    category_id   UUID          NOT NULL,
    name          VARCHAR(150)  NOT NULL,
    item_code     VARCHAR(30)   NOT NULL,
    unit          VARCHAR(20)   NOT NULL,
    minimum_stock NUMERIC(12,2) NOT NULL DEFAULT 0,
    is_active     BOOLEAN       NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_items PRIMARY KEY (id),
    CONSTRAINT uq_items_code UNIQUE (item_code),
    CONSTRAINT fk_items_category FOREIGN KEY (category_id) REFERENCES item_categories (id) ON DELETE RESTRICT,
    CONSTRAINT ck_items_min CHECK (minimum_stock >= 0)
);
CREATE INDEX ix_items_category ON items (category_id);
COMMENT ON TABLE items IS 'Stock-keeping items (stationery, uniforms, lab supplies ...).';

CREATE TABLE suppliers (
    id         UUID         NOT NULL DEFAULT gen_random_uuid(),
    name       VARCHAR(150) NOT NULL,
    phone      VARCHAR(20),
    email      VARCHAR(255),
    address    TEXT,
    ntn_number VARCHAR(20),
    is_active  BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_suppliers PRIMARY KEY (id),
    CONSTRAINT uq_suppliers_name UNIQUE (name)
);
COMMENT ON TABLE  suppliers IS 'Vendors.';
COMMENT ON COLUMN suppliers.ntn_number IS 'NEW. FBR National Tax Number (optional).';

CREATE TABLE purchase_orders (
    id           UUID          NOT NULL DEFAULT gen_random_uuid(),
    order_number VARCHAR(30)   NOT NULL,
    supplier_id  UUID          NOT NULL,
    branch_id    UUID          NOT NULL,
    order_date   DATE          NOT NULL DEFAULT CURRENT_DATE,
    status       VARCHAR(20)   NOT NULL DEFAULT 'draft',
    total_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
    created_by   UUID,
    approved_by  UUID,
    created_at   TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_purchase_orders PRIMARY KEY (id),
    CONSTRAINT uq_purchase_orders_number UNIQUE (order_number),
    CONSTRAINT fk_purchase_orders_supplier FOREIGN KEY (supplier_id) REFERENCES suppliers (id) ON DELETE RESTRICT,
    CONSTRAINT fk_purchase_orders_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT fk_purchase_orders_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT fk_purchase_orders_approved_by FOREIGN KEY (approved_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_purchase_orders_status CHECK (status IN ('draft','submitted','approved','ordered','partially_received','received','cancelled')),
    CONSTRAINT ck_purchase_orders_total CHECK (total_amount >= 0)
);
CREATE INDEX ix_purchase_orders_supplier ON purchase_orders (supplier_id, order_date DESC);
COMMENT ON TABLE  purchase_orders IS 'Procurement orders. total_amount is maintained from purchase_order_items by trigger.';

CREATE TABLE purchase_order_items (
    id                UUID          NOT NULL DEFAULT gen_random_uuid(),
    purchase_order_id UUID          NOT NULL,
    item_id UUID          NOT NULL,
    quantity          NUMERIC(12,2) NOT NULL,
    unit_price        NUMERIC(12,2) NOT NULL,
    line_total        NUMERIC(14,2) GENERATED ALWAYS AS (round(quantity * unit_price, 2)) STORED,
    received_quantity NUMERIC(12,2) NOT NULL DEFAULT 0,
    CONSTRAINT pk_purchase_order_items PRIMARY KEY (id),
    CONSTRAINT uq_purchase_order_items UNIQUE (purchase_order_id, item_id),
    CONSTRAINT fk_purchase_order_items_order FOREIGN KEY (purchase_order_id) REFERENCES purchase_orders (id) ON DELETE CASCADE,
    CONSTRAINT fk_purchase_order_items_item FOREIGN KEY (item_id) REFERENCES items (id) ON DELETE RESTRICT,
    CONSTRAINT ck_purchase_order_items_values CHECK (quantity > 0 AND unit_price >= 0 AND received_quantity >= 0 AND received_quantity <= quantity)
);
CREATE INDEX ix_purchase_order_items_item ON purchase_order_items (item_id);
COMMENT ON TABLE purchase_order_items IS 'Lines of a purchase order.';

CREATE TABLE stores (
    id         UUID         NOT NULL DEFAULT gen_random_uuid(),
    branch_id  UUID         NOT NULL,
    name       VARCHAR(100) NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_stores PRIMARY KEY (id),
    CONSTRAINT uq_stores_name UNIQUE (branch_id, name),
    CONSTRAINT fk_stores_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT
);
COMMENT ON TABLE stores IS 'Stores/storerooms per branch.';

CREATE TABLE stock_movements (
    id                UUID          NOT NULL DEFAULT gen_random_uuid(),
    item_id UUID          NOT NULL,
    store_id UUID          NOT NULL,
    movement_type     VARCHAR(20)   NOT NULL,
    quantity          NUMERIC(12,2) NOT NULL,
    unit_cost         NUMERIC(12,2),
    reference_type    VARCHAR(40),
    reference_id      UUID,
    notes             TEXT,
    created_by        UUID          NOT NULL,
    movement_date     TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_stock_movements PRIMARY KEY (id),
    CONSTRAINT fk_stock_movements_item FOREIGN KEY (item_id) REFERENCES items (id) ON DELETE RESTRICT,
    CONSTRAINT fk_stock_movements_location FOREIGN KEY (store_id) REFERENCES stores (id) ON DELETE RESTRICT,
    CONSTRAINT fk_stock_movements_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_stock_movements_type CHECK (movement_type IN ('purchase_in','issue_out','transfer_in','transfer_out','return_in','adjustment_in','adjustment_out','write_off')),
    CONSTRAINT ck_stock_movements_qty CHECK (quantity > 0)
);
CREATE INDEX ix_stock_movements_item ON stock_movements (item_id, store_id, movement_date);
CREATE INDEX ix_stock_movements_reference ON stock_movements (reference_type, reference_id);
COMMENT ON TABLE  stock_movements IS 'Immutable stock ledger; quantity always positive, direction given by movement_type. Current stock = stock_levels.';

CREATE TABLE assets (
    id            UUID          NOT NULL DEFAULT gen_random_uuid(),
    asset_code    VARCHAR(30)   NOT NULL,
    name          VARCHAR(150)  NOT NULL,
    category_id   UUID          NOT NULL,
    branch_id     UUID          NOT NULL,
    purchase_date DATE,
    purchase_cost NUMERIC(12,2),
    status        VARCHAR(20)   NOT NULL DEFAULT 'in_use',
    created_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_assets PRIMARY KEY (id),
    CONSTRAINT uq_assets_code UNIQUE (asset_code),
    CONSTRAINT fk_assets_category FOREIGN KEY (category_id) REFERENCES item_categories (id) ON DELETE RESTRICT,
    CONSTRAINT fk_assets_branch FOREIGN KEY (branch_id) REFERENCES branches (id) ON DELETE RESTRICT,
    CONSTRAINT ck_assets_cost CHECK (purchase_cost IS NULL OR purchase_cost >= 0),
    CONSTRAINT ck_assets_status CHECK (status IN ('in_use','in_store','under_repair','disposed','lost'))
);
CREATE INDEX ix_assets_branch ON assets (branch_id, status);
COMMENT ON TABLE assets IS 'Fixed assets (computers, projectors, furniture ...).';

CREATE TABLE asset_assignments (
    id            UUID        NOT NULL DEFAULT gen_random_uuid(),
    asset_id      UUID        NOT NULL,
    employee_id   UUID        NOT NULL,
    assigned_date DATE        NOT NULL,
    returned_date DATE,
    assigned_by   UUID,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_asset_assignments PRIMARY KEY (id),
    CONSTRAINT fk_asset_assignments_asset FOREIGN KEY (asset_id) REFERENCES assets (id) ON DELETE RESTRICT,
    CONSTRAINT fk_asset_assignments_employee FOREIGN KEY (employee_id) REFERENCES employees (id) ON DELETE RESTRICT,
    CONSTRAINT fk_asset_assignments_assigned_by FOREIGN KEY (assigned_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_asset_assignments_dates CHECK (returned_date IS NULL OR returned_date >= assigned_date)
);
CREATE UNIQUE INDEX uq_asset_assignments_open ON asset_assignments (asset_id) WHERE returned_date IS NULL;
CREATE INDEX ix_asset_assignments_employee ON asset_assignments (employee_id);
COMMENT ON TABLE asset_assignments IS 'Custody of an asset by an employee over time (one open assignment per asset).';

-- ############################################################################
-- 21. AUDIT, INTEGRATIONS, PRIVACY
-- ############################################################################

-- 21.1 audit_logs
CREATE TABLE audit_logs (
    id          UUID         NOT NULL DEFAULT gen_random_uuid(),
    user_id     UUID,
    action      VARCHAR(50)  NOT NULL,
    module      VARCHAR(50)  NOT NULL,
    entity_type VARCHAR(60)  NOT NULL,
    entity_id   UUID,
    old_values  JSONB,
    new_values  JSONB,
    ip_address  INET,
    user_agent  TEXT,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_audit_logs PRIMARY KEY (id),
    CONSTRAINT fk_audit_logs_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE RESTRICT
);
CREATE INDEX ix_audit_logs_entity ON audit_logs (entity_type, entity_id, created_at DESC);
CREATE INDEX ix_audit_logs_user ON audit_logs (user_id, created_at DESC);
CREATE INDEX ix_audit_logs_created ON audit_logs USING brin (created_at);
COMMENT ON TABLE  audit_logs IS 'Append-only business audit trail inside the school DB (updates/deletes blocked by trigger). user_id NULL = system job.';

-- 21.3 integrations
CREATE TABLE integrations (
    id                     UUID         NOT NULL DEFAULT gen_random_uuid(),
    provider               VARCHAR(50)  NOT NULL,
    integration_type       VARCHAR(20)  NOT NULL,
    credentials_secret_ref VARCHAR(255),
    configuration          JSONB        NOT NULL DEFAULT '{}'::jsonb,
    status                 VARCHAR(20)  NOT NULL DEFAULT 'inactive',
    configured_by          UUID,
    created_at             TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at             TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_integrations PRIMARY KEY (id),
    CONSTRAINT uq_integrations UNIQUE (provider, integration_type),
    CONSTRAINT fk_integrations_configured_by FOREIGN KEY (configured_by) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT ck_integrations_type CHECK (integration_type IN ('sms','whatsapp','email','push','payment_gateway','biometric','other')),
    CONSTRAINT ck_integrations_status CHECK (status IN ('active','inactive','error'))
);
COMMENT ON TABLE  integrations IS 'School-level integrations (own SMS gateway, JazzCash merchant, Firebase project ...).';
COMMENT ON COLUMN integrations.credentials_secret_ref IS 'Secrets-manager reference (was credentials_secret_key). No API keys in the DB.';

-- 21.4 webhooks
CREATE TABLE webhooks (
    id                UUID         NOT NULL DEFAULT gen_random_uuid(),
    provider          VARCHAR(50)  NOT NULL,
    event_id          VARCHAR(150) NOT NULL,
    event_type        VARCHAR(100) NOT NULL,
    payload           JSONB        NOT NULL,
    signature_valid   BOOLEAN,
    processing_status VARCHAR(20)  NOT NULL DEFAULT 'received',
    error_message     TEXT,
    received_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    processed_at      TIMESTAMPTZ,
    CONSTRAINT pk_webhooks PRIMARY KEY (id),
    CONSTRAINT uq_webhooks UNIQUE (provider, event_id),
    CONSTRAINT ck_webhooks_status CHECK (processing_status IN ('received','processing','processed','failed','ignored'))
);
CREATE INDEX ix_webhooks_pending ON webhooks (processing_status, received_at) WHERE processing_status IN ('received','failed');
COMMENT ON TABLE webhooks IS 'Inbound callbacks for this school (payment gateways, SMS DLRs). UNIQUE(provider,event_id) = idempotency.';

-- 21.5 exports
CREATE TABLE exports (
    id            UUID        NOT NULL DEFAULT gen_random_uuid(),
    requested_by  UUID        NOT NULL,
    export_type   VARCHAR(50) NOT NULL,
    filters       JSONB       NOT NULL DEFAULT '{}'::jsonb,
    file_path     TEXT,
    status        VARCHAR(20) NOT NULL DEFAULT 'queued',
    error_message TEXT,
    completed_at  TIMESTAMPTZ,
    expires_at    TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_exports PRIMARY KEY (id),
    CONSTRAINT fk_exports_requested_by FOREIGN KEY (requested_by) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT ck_exports_status CHECK (status IN ('queued','running','completed','failed','expired'))
);
CREATE INDEX ix_exports_user ON exports (requested_by, created_at DESC);
COMMENT ON TABLE exports IS 'Async report/data exports (requires reports.export). Files expire.';

-- 21.6 consents
CREATE TABLE consents (
    id              UUID        NOT NULL DEFAULT gen_random_uuid(),
    user_id         UUID        NOT NULL,
    consent_type    VARCHAR(50) NOT NULL,
    consent_version VARCHAR(20) NOT NULL,
    accepted_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    revoked_at      TIMESTAMPTZ,
    ip_address      INET,
    CONSTRAINT pk_consents PRIMARY KEY (id),
    CONSTRAINT uq_consents UNIQUE (user_id, consent_type, consent_version),
    CONSTRAINT fk_consents_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT ck_consents_dates CHECK (revoked_at IS NULL OR revoked_at >= accepted_at)
);
COMMENT ON TABLE consents IS 'Terms/privacy/photo-publication consents per user and version.';

-- 21.7 retention_rules
CREATE TABLE retention_rules (
    id                    UUID        NOT NULL DEFAULT gen_random_uuid(),
    entity_type           VARCHAR(60) NOT NULL,
    retention_period_days INTEGER     NOT NULL,
    action_after_expiry   VARCHAR(20) NOT NULL,
    is_active             BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_retention_rules PRIMARY KEY (id),
    CONSTRAINT uq_retention_rules_entity UNIQUE (entity_type),
    CONSTRAINT ck_retention_rules_days CHECK (retention_period_days > 0),
    CONSTRAINT ck_retention_rules_action CHECK (action_after_expiry IN ('delete','anonymize','archive'))
);
COMMENT ON TABLE retention_rules IS 'Retention rules applied by a scheduled job (e.g. gps_logs 90 days, notifications 365 days).';

-- ############################################################################
-- SUPPORTING INDEXES FOR FOREIGN KEYS
-- FK columns that are (a) used to list children of a parent or (b) touched by an
-- ON DELETE CASCADE / SET NULL action. FKs to small reference tables (branches,
-- sessions, categories, leave types) and actor columns (*_by) are intentionally
-- left unindexed to avoid write amplification on hot tables.
-- ############################################################################
CREATE INDEX ix_attendance_corrections_attendance ON attendance_corrections (attendance_id);
CREATE INDEX ix_exam_schedules_exam_subject ON exam_schedules (exam_paper_id);
CREATE INDEX ix_marks_enrollment ON marks (enrollment_id);
CREATE INDEX ix_teacher_subjects_class_subject ON teacher_subjects (class_subject_id);
CREATE INDEX ix_online_payments_invoice ON online_payments (invoice_id) WHERE invoice_id IS NOT NULL;
CREATE INDEX ix_online_payments_payment ON online_payments (payment_id) WHERE payment_id IS NOT NULL;
CREATE INDEX ix_payments_parent ON payments (paid_by_parent_id) WHERE paid_by_parent_id IS NOT NULL;
CREATE INDEX ix_transactions_journal ON transactions (journal_entry_id);
CREATE INDEX ix_conversations_student ON conversations (student_id) WHERE student_id IS NOT NULL;
CREATE INDEX ix_leave_requests_parent ON leave_requests (parent_id, start_date DESC);
CREATE INDEX ix_timetable_history_period ON timetable_history (timetable_slot_id) WHERE timetable_slot_id IS NOT NULL;
CREATE INDEX ix_substitutions_task ON substitutions (staff_task_id) WHERE staff_task_id IS NOT NULL;
CREATE INDEX ix_delegated_actions_task ON delegated_actions (staff_task_id) WHERE staff_task_id IS NOT NULL;
CREATE INDEX ix_login_sessions_device ON login_sessions (device_id) WHERE device_id IS NOT NULL;
CREATE INDEX ix_lesson_plans_topic ON lesson_plans (topic_id) WHERE topic_id IS NOT NULL;
CREATE INDEX ix_staff_tasks_teacher ON staff_tasks (related_teacher_id, related_date) WHERE related_teacher_id IS NOT NULL;
CREATE INDEX ix_transfers_from_enrollment ON transfers (from_enrollment_id);


-- =============================================================================
-- PART 2 - FUNCTIONS, TRIGGERS, VIEWS
-- Convention: the application runs   SET LOCAL app.current_user_id = '<uuid>'
-- inside each transaction so triggers can attribute automatic history rows.
-- =============================================================================

CREATE OR REPLACE FUNCTION app_current_user_id() RETURNS uuid
LANGUAGE sql STABLE AS $$
    SELECT NULLIF(current_setting('app.current_user_id', true), '')::uuid
$$;
COMMENT ON FUNCTION app_current_user_id() IS 'users.id of the acting user, from the app.current_user_id transaction setting (NULL if unset).';

-- ---------------------------------------------------------------- updated_at
CREATE OR REPLACE FUNCTION set_updated_at() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END;
$$;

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

-- ---------------------------------------------------------------- append-only logs
CREATE OR REPLACE FUNCTION prevent_modification() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% is append-only; % is not allowed', TG_TABLE_NAME, TG_OP
        USING ERRCODE = 'insufficient_privilege';
END;
$$;
CREATE TRIGGER trg_audit_logs_append_only BEFORE UPDATE OR DELETE ON audit_logs
    FOR EACH ROW EXECUTE FUNCTION prevent_modification();
CREATE TRIGGER trg_delegated_actions_append_only BEFORE UPDATE OR DELETE ON delegated_actions
    FOR EACH ROW EXECUTE FUNCTION prevent_modification();
CREATE TRIGGER trg_stock_movements_append_only BEFORE UPDATE OR DELETE ON stock_movements
    FOR EACH ROW EXECUTE FUNCTION prevent_modification();

-- ---------------------------------------------------------------- student status history
CREATE OR REPLACE FUNCTION log_student_status_change() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'INSERT' OR NEW.status IS DISTINCT FROM OLD.status THEN
        INSERT INTO student_status_history (student_id, old_status, new_status, effective_date, changed_by)
        VALUES (NEW.id, CASE WHEN TG_OP = 'UPDATE' THEN OLD.status END, NEW.status, CURRENT_DATE, app_current_user_id());
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_students_status_history AFTER INSERT OR UPDATE OF status ON students
    FOR EACH ROW EXECUTE FUNCTION log_student_status_change();

-- ---------------------------------------------------------------- teacher assignment consistency
CREATE OR REPLACE FUNCTION check_teacher_assignment() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_cs class_subjects%ROWTYPE; v_section_class uuid;
BEGIN
    SELECT * INTO v_cs FROM class_subjects WHERE id = NEW.class_subject_id;
    SELECT class_id INTO v_section_class FROM sections WHERE id = NEW.section_id;
    IF v_section_class IS DISTINCT FROM v_cs.class_id THEN
        RAISE EXCEPTION 'Section % does not belong to the class of class_subject %', NEW.section_id, NEW.class_subject_id;
    END IF;
    IF NEW.session_id IS DISTINCT FROM v_cs.session_id THEN
        RAISE EXCEPTION 'teacher_subjects.session_id must equal class_subjects.session_id';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_teacher_subjects_check BEFORE INSERT OR UPDATE ON teacher_subjects
    FOR EACH ROW EXECUTE FUNCTION check_teacher_assignment();

-- ---------------------------------------------------------------- timetable conflicts
CREATE OR REPLACE FUNCTION check_timetable_conflict() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_tt      timetables%ROWTYPE;
    v_teacher uuid;
    v_hit     uuid;
BEGIN
    -- serialise timetable edits so concurrent inserts cannot both pass the check
    PERFORM pg_advisory_xact_lock(hashtext(current_schema() || ':timetable_slots'));  -- per school, not database-wide
    SELECT * INTO v_tt FROM timetables WHERE id = NEW.timetable_id;
    IF v_tt.status = 'archived' THEN RETURN NEW; END IF;

    -- 1. section overlap (same section, any live timetable version overlapping in dates)
    SELECT p.id INTO v_hit
      FROM timetable_slots p JOIN timetables t ON t.id = p.timetable_id
     WHERE p.id <> NEW.id AND t.section_id = v_tt.section_id AND t.status <> 'archived'
       AND p.day_of_week = NEW.day_of_week AND p.start_time < NEW.end_time AND NEW.start_time < p.end_time
       AND daterange(t.effective_from, t.effective_to, '[]') && daterange(v_tt.effective_from, v_tt.effective_to, '[]')
     LIMIT 1;
    IF v_hit IS NOT NULL THEN
        RAISE EXCEPTION 'Timetable conflict: section already has period % at this time', v_hit USING ERRCODE = 'exclusion_violation';
    END IF;

    -- 2. teacher overlap
    IF NEW.teacher_subject_id IS NOT NULL THEN
        SELECT teacher_id INTO v_teacher FROM teacher_subjects WHERE id = NEW.teacher_subject_id;
        SELECT p.id INTO v_hit
          FROM timetable_slots p
          JOIN timetables t ON t.id = p.timetable_id
          JOIN teacher_subjects ta ON ta.id = p.teacher_subject_id
         WHERE p.id <> NEW.id AND ta.teacher_id = v_teacher AND t.status <> 'archived'
           AND p.day_of_week = NEW.day_of_week AND p.start_time < NEW.end_time AND NEW.start_time < p.end_time
           AND daterange(t.effective_from, t.effective_to, '[]') && daterange(v_tt.effective_from, v_tt.effective_to, '[]')
         LIMIT 1;
        IF v_hit IS NOT NULL THEN
            RAISE EXCEPTION 'Timetable conflict: teacher already scheduled in period %', v_hit USING ERRCODE = 'exclusion_violation';
        END IF;
    END IF;

    -- 3. classroom overlap
    IF NEW.room_id IS NOT NULL THEN
        SELECT p.id INTO v_hit
          FROM timetable_slots p JOIN timetables t ON t.id = p.timetable_id
         WHERE p.id <> NEW.id AND p.room_id = NEW.room_id AND t.status <> 'archived'
           AND p.day_of_week = NEW.day_of_week AND p.start_time < NEW.end_time AND NEW.start_time < p.end_time
           AND daterange(t.effective_from, t.effective_to, '[]') && daterange(v_tt.effective_from, v_tt.effective_to, '[]')
         LIMIT 1;
        IF v_hit IS NOT NULL THEN
            RAISE EXCEPTION 'Timetable conflict: classroom already booked in period %', v_hit USING ERRCODE = 'exclusion_violation';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_timetable_slots_conflict BEFORE INSERT OR UPDATE ON timetable_slots
    FOR EACH ROW EXECUTE FUNCTION check_timetable_conflict();

CREATE OR REPLACE FUNCTION log_timetable_change() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        -- the parent timetable may be deleted in the same statement (cascade); skip logging then
        IF EXISTS (SELECT 1 FROM timetables WHERE id = OLD.timetable_id) THEN
            INSERT INTO timetable_history (timetable_slot_id, timetable_id, change_type, old_values, changed_by)
            VALUES (NULL, OLD.timetable_id, 'delete', to_jsonb(OLD), app_current_user_id());
        END IF;
        RETURN OLD;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO timetable_history (timetable_slot_id, timetable_id, change_type, old_values, new_values, changed_by)
        VALUES (NEW.id, NEW.timetable_id, 'update', to_jsonb(OLD), to_jsonb(NEW), app_current_user_id());
    ELSE
        INSERT INTO timetable_history (timetable_slot_id, timetable_id, change_type, new_values, changed_by)
        VALUES (NEW.id, NEW.timetable_id, 'insert', to_jsonb(NEW), app_current_user_id());
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_timetable_slots_log AFTER INSERT OR UPDATE OR DELETE ON timetable_slots
    FOR EACH ROW EXECUTE FUNCTION log_timetable_change();

-- ---------------------------------------------------------------- grading bands must not overlap
CREATE OR REPLACE FUNCTION check_grading_band_overlap() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM grade_bands d
               WHERE d.grading_scale_id = NEW.grading_scale_id AND d.id <> NEW.id
                 AND numrange(d.minimum_percentage, d.maximum_percentage, '[]')
                  && numrange(NEW.minimum_percentage, NEW.maximum_percentage, '[]')) THEN
        RAISE EXCEPTION 'Grade band % overlaps another band of the same scale', NEW.grade USING ERRCODE = 'exclusion_violation';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_grade_bands_overlap BEFORE INSERT OR UPDATE ON grade_bands
    FOR EACH ROW EXECUTE FUNCTION check_grading_band_overlap();

-- ---------------------------------------------------------------- marks bounds
CREATE OR REPLACE FUNCTION check_student_marks() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_es exam_papers%ROWTYPE;
BEGIN
    SELECT * INTO v_es FROM exam_papers WHERE id = NEW.exam_paper_id;
    IF NEW.theory_obtained > v_es.theory_marks OR NEW.practical_obtained > v_es.practical_marks THEN
        RAISE EXCEPTION 'Obtained marks exceed the paper maximum (theory %, practical %)', v_es.theory_marks, v_es.practical_marks
            USING ERRCODE = 'check_violation';
    END IF;
    IF TG_OP = 'UPDATE' AND OLD.approval_status = 'locked'
       AND (NEW.theory_obtained IS DISTINCT FROM OLD.theory_obtained OR NEW.practical_obtained IS DISTINCT FROM OLD.practical_obtained) THEN
        RAISE EXCEPTION 'Marks are locked (published); unlock through the approval workflow first';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_marks_check BEFORE INSERT OR UPDATE ON marks
    FOR EACH ROW EXECUTE FUNCTION check_student_marks();

CREATE OR REPLACE FUNCTION check_assignment_grade() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_total numeric;
BEGIN
    SELECT a.total_marks INTO v_total
      FROM submissions s JOIN assignments a ON a.id = s.assignment_id
     WHERE s.id = NEW.submission_id;
    IF NEW.marks_obtained > v_total THEN
        RAISE EXCEPTION 'marks_obtained % exceeds assignment total %', NEW.marks_obtained, v_total USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_grades_check BEFORE INSERT OR UPDATE ON grades
    FOR EACH ROW EXECUTE FUNCTION check_assignment_grade();

-- ---------------------------------------------------------------- fee invoice maths
CREATE OR REPLACE FUNCTION recalc_invoice_subtotal() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_invoice uuid := COALESCE(NEW.invoice_id, OLD.invoice_id);
BEGIN
    UPDATE invoices i
       SET subtotal = COALESCE((SELECT sum(total_amount) FROM invoice_items WHERE invoice_id = v_invoice), 0)
     WHERE i.id = v_invoice;
    IF TG_OP = 'UPDATE' AND OLD.invoice_id <> NEW.invoice_id THEN
        UPDATE invoices i
           SET subtotal = COALESCE((SELECT sum(total_amount) FROM invoice_items WHERE invoice_id = OLD.invoice_id), 0)
         WHERE i.id = OLD.invoice_id;
    END IF;
    RETURN NULL;
END;
$$;
CREATE TRIGGER trg_invoice_items_subtotal AFTER INSERT OR UPDATE OR DELETE ON invoice_items
    FOR EACH ROW EXECUTE FUNCTION recalc_invoice_subtotal();

CREATE OR REPLACE FUNCTION recalc_invoice_paid(p_invoice uuid) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE v_paid numeric(12,2);
BEGIN
    SELECT COALESCE(sum(a.allocated_amount), 0) INTO v_paid
      FROM payment_allocations a JOIN payments p ON p.id = a.payment_id
     WHERE a.invoice_id = p_invoice AND p.status IN ('confirmed','partially_refunded');
    UPDATE invoices i
       SET paid_amount = v_paid,
           status = CASE
                      WHEN i.status IN ('draft','cancelled','void') THEN i.status
                      WHEN v_paid >= i.total_amount THEN 'paid'
                      WHEN v_paid > 0 THEN 'partially_paid'
                      WHEN i.due_date < CURRENT_DATE THEN 'overdue'
                      ELSE 'issued' END
     WHERE i.id = p_invoice;
END;
$$;
COMMENT ON FUNCTION recalc_invoice_paid(uuid) IS 'Derives invoices.paid_amount/status from allocations of confirmed payments.';

CREATE OR REPLACE FUNCTION on_payment_allocation_change() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_payment_amount numeric; v_allocated numeric;
BEGIN
    IF TG_OP IN ('INSERT','UPDATE') THEN
        SELECT amount INTO v_payment_amount FROM payments WHERE id = NEW.payment_id FOR UPDATE;
        SELECT COALESCE(sum(allocated_amount), 0) INTO v_allocated FROM payment_allocations WHERE payment_id = NEW.payment_id;
        IF v_allocated > v_payment_amount THEN
            RAISE EXCEPTION 'Allocations (%) exceed payment amount (%)', v_allocated, v_payment_amount USING ERRCODE = 'check_violation';
        END IF;
        PERFORM recalc_invoice_paid(NEW.invoice_id);
    END IF;
    IF TG_OP IN ('UPDATE','DELETE') THEN
        PERFORM recalc_invoice_paid(OLD.invoice_id);
    END IF;
    RETURN NULL;
END;
$$;
CREATE TRIGGER trg_payment_allocations_change AFTER INSERT OR UPDATE OR DELETE ON payment_allocations
    FOR EACH ROW EXECUTE FUNCTION on_payment_allocation_change();

CREATE OR REPLACE FUNCTION protect_fee_payment() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF OLD.status <> 'pending' AND OLD.status <> 'failed' THEN
            RAISE EXCEPTION 'Payment % (%) cannot be deleted; reverse or refund it', OLD.receipt_number, OLD.status;
        END IF;
        RETURN OLD;
    END IF;
    IF OLD.status IN ('confirmed','partially_refunded','refunded','reversed') AND (
          NEW.amount IS DISTINCT FROM OLD.amount OR NEW.student_id IS DISTINCT FROM OLD.student_id
       OR NEW.payment_date IS DISTINCT FROM OLD.payment_date OR NEW.payment_method IS DISTINCT FROM OLD.payment_method
       OR NEW.receipt_number IS DISTINCT FROM OLD.receipt_number
       OR NEW.status NOT IN ('confirmed','partially_refunded','refunded','reversed')) THEN
        RAISE EXCEPTION 'Confirmed payment % is immutable; use refunds or status = reversed', OLD.receipt_number;
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_payments_protect BEFORE UPDATE OR DELETE ON payments
    FOR EACH ROW EXECUTE FUNCTION protect_fee_payment();

CREATE OR REPLACE FUNCTION on_fee_payment_status_change() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE r record;
BEGIN
    IF NEW.status IS DISTINCT FROM OLD.status THEN
        FOR r IN SELECT DISTINCT invoice_id FROM payment_allocations WHERE payment_id = NEW.id LOOP
            PERFORM recalc_invoice_paid(r.invoice_id);
        END LOOP;
    END IF;
    RETURN NULL;
END;
$$;
CREATE TRIGGER trg_payments_status AFTER UPDATE OF status ON payments
    FOR EACH ROW EXECUTE FUNCTION on_fee_payment_status_change();

CREATE OR REPLACE FUNCTION check_fee_refund_total() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_amount numeric; v_refunded numeric;
BEGIN
    SELECT amount INTO v_amount FROM payments WHERE id = NEW.payment_id FOR UPDATE;
    SELECT COALESCE(sum(amount), 0) INTO v_refunded FROM refunds
     WHERE payment_id = NEW.payment_id AND status <> 'rejected' AND id <> NEW.id;
    IF NEW.status <> 'rejected' AND v_refunded + NEW.amount > v_amount THEN
        RAISE EXCEPTION 'Refunds (%) would exceed payment amount (%)', v_refunded + NEW.amount, v_amount USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_refunds_total BEFORE INSERT OR UPDATE ON refunds
    FOR EACH ROW EXECUTE FUNCTION check_fee_refund_total();

-- ---------------------------------------------------------------- double-entry rules
CREATE OR REPLACE FUNCTION check_journal_entry() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_debit numeric; v_credit numeric; v_lines int; v_period accounting_periods%ROWTYPE;
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.status <> 'draft' THEN
            RAISE EXCEPTION 'Journal entries must be created as draft, then posted';
        END IF;
        RETURN NEW;
    END IF;
    IF TG_OP = 'DELETE' THEN
        IF OLD.status <> 'draft' THEN RAISE EXCEPTION 'Only draft journal entries can be deleted'; END IF;
        RETURN OLD;
    END IF;
    -- UPDATE
    IF OLD.status IN ('posted','reversed','void') THEN
        IF NOT (OLD.status = 'posted' AND NEW.status = 'reversed')
           OR NEW.entry_date IS DISTINCT FROM OLD.entry_date OR NEW.accounting_period_id IS DISTINCT FROM OLD.accounting_period_id THEN
            RAISE EXCEPTION 'Posted journal entry % is immutable (only posted -> reversed is allowed)', OLD.entry_number;
        END IF;
        RETURN NEW;
    END IF;
    IF NEW.status = 'posted' THEN
        SELECT * INTO v_period FROM accounting_periods WHERE id = NEW.accounting_period_id;
        IF v_period.status <> 'open' THEN
            RAISE EXCEPTION 'Accounting period % is %', v_period.name, v_period.status;
        END IF;
        IF NEW.entry_date NOT BETWEEN v_period.start_date AND v_period.end_date THEN
            RAISE EXCEPTION 'entry_date % is outside accounting period %', NEW.entry_date, v_period.name;
        END IF;
        SELECT COALESCE(sum(debit), 0), COALESCE(sum(credit), 0), count(*) INTO v_debit, v_credit, v_lines
          FROM journal_lines WHERE journal_entry_id = NEW.id;
        IF v_lines < 2 OR v_debit <> v_credit OR v_debit = 0 THEN
            RAISE EXCEPTION 'Journal entry % is unbalanced (debit %, credit %, lines %)', NEW.entry_number, v_debit, v_credit, v_lines
                USING ERRCODE = 'check_violation';
        END IF;
        NEW.posted_at := COALESCE(NEW.posted_at, now());
        NEW.posted_by := COALESCE(NEW.posted_by, app_current_user_id());
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_journal_entries_check BEFORE INSERT OR UPDATE OR DELETE ON journal_entries
    FOR EACH ROW EXECUTE FUNCTION check_journal_entry();

CREATE OR REPLACE FUNCTION protect_journal_lines() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_status text;
BEGIN
    SELECT status INTO v_status FROM journal_entries WHERE id = COALESCE(NEW.journal_entry_id, OLD.journal_entry_id);
    -- v_status IS NULL: parent already deleted in the same cascade
    IF v_status IS NOT NULL AND v_status <> 'draft' THEN
        RAISE EXCEPTION 'Lines of a % journal entry cannot be changed', v_status;
    END IF;
    RETURN COALESCE(NEW, OLD);
END;
$$;
CREATE TRIGGER trg_journal_lines_protect BEFORE INSERT OR UPDATE OR DELETE ON journal_lines
    FOR EACH ROW EXECUTE FUNCTION protect_journal_lines();

-- ---------------------------------------------------------------- salary periods must not overlap
CREATE OR REPLACE FUNCTION check_salary_overlap() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM pg_advisory_xact_lock(hashtext('salary:' || NEW.employee_id::text));
    IF EXISTS (SELECT 1 FROM salaries s
               WHERE s.employee_id = NEW.employee_id AND s.id <> NEW.id
                 AND daterange(s.effective_from, s.effective_to, '[]') && daterange(NEW.effective_from, NEW.effective_to, '[]')) THEN
        RAISE EXCEPTION 'Salary period overlaps an existing salary structure for employee %', NEW.employee_id
            USING ERRCODE = 'exclusion_violation';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_salaries_overlap BEFORE INSERT OR UPDATE ON salaries
    FOR EACH ROW EXECUTE FUNCTION check_salary_overlap();

-- ---------------------------------------------------------------- messaging: sender must participate
CREATE OR REPLACE FUNCTION check_message_sender() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM conversation_members
                   WHERE conversation_id = NEW.conversation_id AND user_id = NEW.sender_id AND left_at IS NULL) THEN
        RAISE EXCEPTION 'User % is not an active participant of thread %', NEW.sender_id, NEW.conversation_id
            USING ERRCODE = 'insufficient_privilege';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_messages_sender BEFORE INSERT ON messages
    FOR EACH ROW EXECUTE FUNCTION check_message_sender();

-- ---------------------------------------------------------------- purchase order total
CREATE OR REPLACE FUNCTION recalc_purchase_order_total() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_po uuid := COALESCE(NEW.purchase_order_id, OLD.purchase_order_id);
BEGIN
    UPDATE purchase_orders
       SET total_amount = COALESCE((SELECT sum(line_total) FROM purchase_order_items WHERE purchase_order_id = v_po), 0)
     WHERE id = v_po;
    RETURN NULL;
END;
$$;
CREATE TRIGGER trg_purchase_order_items_total AFTER INSERT OR UPDATE OR DELETE ON purchase_order_items
    FOR EACH ROW EXECUTE FUNCTION recalc_purchase_order_total();

-- ---------------------------------------------------------------- compatibility & convenience views
CREATE VIEW attendance_settings AS
SELECT id, setting_key, setting_value, updated_by, updated_at
FROM settings WHERE category = 'attendance';
COMMENT ON VIEW attendance_settings IS 'Compatibility view for spec table 10.6 (merged into settings, category = attendance).';

CREATE VIEW parent_app_settings AS
SELECT id, feature_key, is_enabled, configuration, updated_by, updated_at
FROM app_features WHERE app_type = 'parent';
COMMENT ON VIEW parent_app_settings IS 'Compatibility view for spec table 17.1.';

CREATE VIEW teacher_app_settings AS
SELECT id, feature_key, is_enabled, configuration, updated_by, updated_at
FROM app_features WHERE app_type = 'teacher';
COMMENT ON VIEW teacher_app_settings IS 'Compatibility view for spec table 17.2.';

CREATE VIEW student_documents_access AS
SELECT id, student_id, document_type, file_path, visible_to_parent, published_by, published_at
FROM student_documents WHERE published_at IS NOT NULL;
COMMENT ON VIEW student_documents_access IS 'Compatibility view for spec table 17.4 (merged into student_documents).';

CREATE VIEW employee_salary_history AS
SELECT id, employee_id, basic_salary, allowances, deductions, effective_from, effective_to, changed_by
FROM salaries;
COMMENT ON VIEW employee_salary_history IS 'Compatibility view for spec table 8.9 (merged into salaries).';

CREATE VIEW current_salaries AS
SELECT s.employee_id, s.basic_salary, s.allowances, s.deductions,
       s.basic_salary + s.allowances - s.deductions AS gross_net, s.effective_from
FROM salaries s
WHERE s.effective_from <= CURRENT_DATE AND (s.effective_to IS NULL OR s.effective_to >= CURRENT_DATE);
COMMENT ON VIEW current_salaries IS 'Replaces employees.basic_salary (removed to avoid three copies of salary).';

CREATE VIEW current_enrollments AS
SELECT e.student_id, e.id AS enrollment_id, e.session_id, e.branch_id, e.class_id, e.section_id,
       e.roll_number, s.admission_no, s.full_name, s.status AS student_status
FROM enrollments e JOIN students s ON s.id = e.student_id
WHERE e.is_current AND s.deleted_at IS NULL;
COMMENT ON VIEW current_enrollments IS 'Current class/section of each active student.';

CREATE VIEW student_list AS
SELECT s.id, s.admission_no, s.full_name, s.gender, s.date_of_birth, s.photo, s.status,
       e.class_id, e.section_id, e.roll_number
FROM students s
LEFT JOIN enrollments e ON e.student_id = s.id AND e.is_current
WHERE s.deleted_at IS NULL;
COMMENT ON VIEW student_list IS 'Non-sensitive student listing (no B-Form, no medical data) for broad read roles.';

-- Billable counts for platform subscription billing (read daily by the platform usage job and written to the
-- master database's school_usage as billable_students / billable_teachers)
CREATE VIEW billable_counts AS
SELECT (SELECT count(*) FROM students WHERE status = 'active' AND deleted_at IS NULL) AS billable_students,
       (SELECT count(*) FROM teachers tp JOIN employees e ON e.id = tp.employee_id
        WHERE e.employment_status IN ('active','on_leave') AND e.deleted_at IS NULL) AS billable_teachers,
       now() AS counted_at;
COMMENT ON VIEW billable_counts IS 'Students and teachers this school is billed for: active, not deleted students; employees with a teacher profile who are active or on leave.';

CREATE VIEW stock_levels AS
SELECT m.item_id, m.store_id,
       sum(CASE WHEN m.movement_type IN ('purchase_in','transfer_in','return_in','adjustment_in') THEN m.quantity ELSE -m.quantity END) AS quantity_on_hand
FROM stock_movements m
GROUP BY m.item_id, m.store_id;
COMMENT ON VIEW stock_levels IS 'Current stock per item and location, derived from the stock ledger.';

-- =============================================================================
-- PART 3 - PIN FUNCTIONS TO THIS SCHOOL'S SCHEMA + SCHEMA VERSION STAMP
-- =============================================================================
-- Functions look up table names through search_path at run time. Pinning each function's search_path
-- to this schema means a trigger always works on this school's tables, even if a connection's
-- search_path is wrong, so one school's trigger can never read or write another school's data.
DO $$
DECLARE f record;
BEGIN
    FOR f IN SELECT p.oid::regprocedure AS sig
             FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE n.nspname = current_schema()
    LOOP
        EXECUTE format('ALTER FUNCTION %s SET search_path = %I, pg_temp', f.sig, current_schema());
    END LOOP;
END $$;

INSERT INTO migrations (version, description) VALUES ('1.0.0', 'Initial tenant schema (database_final)');

-- End of tenant_schema.sql
