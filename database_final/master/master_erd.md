# Master database - ER diagrams

Platform database: **30 tables, 39 foreign keys**. School data is not here: each school lives in its own schema (see `../tenant/tenant_erd.md`); the master database points to it only through `school_schemas` / `shared_databases`, never with a foreign key.

## How to read and edit these diagrams

* The diagrams are written in **Mermaid** (plain text inside ```` ```mermaid ```` blocks). They render on GitHub,
  GitLab, VS Code (Markdown preview with Mermaid support), Notion, Obsidian and <https://mermaid.live>, where you can
  edit a block and export it as PNG or SVG.
* Each entity lists `type name KEYS "comment"`. Keys: **PK** primary key, **FK** foreign key, **UK** unique.
  The comment says which table an FK refers to (`ref ...`) or that the column is `nullable`.
* Lines read from the referenced (parent) table to the referencing (child) table:

  | Symbol | Meaning |
  |---|---|
  | `parent \|\|--o{ child` | every child row has exactly one parent; a parent has zero or more children |
  | `parent \|o--o{ child` | the FK is optional (nullable): a child has zero or one parent |
  | `parent \|\|--o\| child` | one-to-one (the FK column is unique) |

  The text on a line is the FK column (several columns = composite FK).
* **When you change the schema**, edit `master_schema.sql` first (it is the source of truth), then update the matching entity
  and lines here and in `master_schema.dbml` so all three stay in sync.


## Contents

1. [Overview of modules](#overview-of-modules)
2. [Full diagram](#full-diagram)
3. [Platform identity access](#platform-identity-access)
4. [Tenant registry](#tenant-registry)
5. [Subscriptions billing](#subscriptions-billing)
6. [Platform operations](#platform-operations)

## Overview of modules

Arrows point from a module to the module it references; the number is how many foreign keys.

```mermaid
flowchart LR
    platform_identity_access["Platform identity access<br/>8 tables"]
    tenant_registry["Tenant registry<br/>8 tables"]
    subscriptions_billing["Subscriptions billing<br/>6 tables"]
    platform_operations["Platform operations<br/>8 tables"]
    platform_operations -->|6| platform_identity_access
    platform_operations -->|2| tenant_registry
    subscriptions_billing -->|3| platform_identity_access
    subscriptions_billing -->|1| platform_operations
    subscriptions_billing -->|2| tenant_registry
    tenant_registry -->|4| platform_identity_access
```

## Full diagram

All master tables and every foreign key.

```mermaid
erDiagram
    admin_logins {
        uuid id PK
        uuid user_id FK "ref admins"
        varchar attempted_email "nullable"
        inet ip_address "nullable"
        text user_agent "nullable"
        varchar status
        varchar failure_reason "nullable"
        timestamptz logged_at
    }
    admin_otp_codes {
        uuid id PK
        uuid user_id FK "ref admins"
        varchar purpose
        varchar token_hash UK
        timestamptz expires_at
        timestamptz consumed_at "nullable"
        timestamptz created_at
    }
    admin_permissions {
        uuid id PK
        varchar module
        varchar permission_key UK
        varchar name
        text description "nullable"
        timestamptz created_at
    }
    admin_role_permissions {
        uuid id PK
        uuid role_id FK "ref admin_roles"
        uuid permission_id FK "ref admin_permissions"
        timestamptz created_at
    }
    admin_roles {
        uuid id PK
        varchar name
        varchar slug UK
        text description "nullable"
        boolean is_system
        timestamptz created_at
        timestamptz updated_at
    }
    admin_sessions {
        uuid id PK
        uuid user_id FK "ref admins"
        varchar session_token_hash UK
        inet ip_address "nullable"
        text user_agent "nullable"
        timestamptz created_at
        timestamptz last_seen_at "nullable"
        timestamptz expires_at
        timestamptz revoked_at "nullable"
    }
    admin_user_roles {
        uuid id PK
        uuid user_id FK "ref admins"
        uuid role_id FK "ref admin_roles"
        uuid assigned_by FK "ref admins"
        timestamptz assigned_at
    }
    admins {
        uuid id PK
        varchar name
        varchar email
        varchar phone "nullable"
        varchar password_hash
        varchar status
        boolean two_factor_enabled
        smallint failed_login_count
        timestamptz locked_until "nullable"
        timestamptz email_verified_at "nullable"
        timestamptz last_login_at "nullable"
        timestamptz password_changed_at "nullable"
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    announcements {
        uuid id PK
        varchar title
        text content
        varchar target_type
        jsonb target_filter
        timestamptz publish_at
        timestamptz expires_at "nullable"
        varchar status
        uuid created_by FK "ref admins"
        timestamptz created_at
        timestamptz updated_at
    }
    audit_logs {
        uuid id PK
        uuid tenant_id FK "ref schools"
        uuid actor_id FK "ref admins"
        varchar action
        varchar entity_type
        uuid entity_id "nullable"
        jsonb old_values "nullable"
        jsonb new_values "nullable"
        jsonb metadata
        inet ip_address "nullable"
        text user_agent "nullable"
        timestamptz created_at
    }
    backups {
        uuid id PK
        uuid tenant_id FK "ref schools"
        varchar backup_type
        text storage_path "nullable"
        bigint file_size "nullable"
        varchar checksum "nullable"
        varchar status
        uuid triggered_by FK "ref admins"
        timestamptz started_at "nullable"
        timestamptz completed_at "nullable"
        timestamptz expires_at "nullable"
        timestamptz created_at
    }
    integrations {
        uuid id PK
        varchar provider
        varchar integration_type
        jsonb configuration
        varchar configuration_secret_ref "nullable"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    invoice_lines {
        uuid id PK
        uuid invoice_id FK "ref invoices"
        varchar line_type
        varchar description
        integer quantity
        numeric unit_price
        numeric amount "nullable"
        timestamptz created_at
    }
    invoices {
        uuid id PK
        uuid tenant_id FK "ref schools, subscriptions"
        uuid subscription_id FK "ref subscriptions"
        varchar invoice_number UK
        date period_start "nullable"
        date period_end "nullable"
        char currency
        numeric subtotal
        numeric tax_amount
        numeric discount_amount
        numeric total_amount "nullable"
        date issue_date
        date due_date
        varchar status
        timestamptz paid_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    notifications {
        uuid id PK
        uuid recipient_id FK "ref admins"
        varchar title
        text message
        varchar channel
        varchar status
        timestamptz sent_at "nullable"
        timestamptz read_at "nullable"
        timestamptz created_at
    }
    payments {
        uuid id PK
        uuid invoice_id FK "ref invoices"
        numeric amount
        char currency
        varchar payment_method
        varchar transaction_reference "nullable"
        varchar provider_reference "nullable"
        varchar status
        timestamptz paid_at "nullable"
        text proof_file_path "nullable"
        text notes "nullable"
        uuid recorded_by FK "ref admins"
        uuid verified_by FK "ref admins"
        timestamptz verified_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    plan_features {
        uuid id PK
        uuid plan_id FK "ref plans"
        varchar feature_key
        boolean is_enabled
        integer limit_value "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    plans {
        uuid id PK
        varchar name
        varchar slug UK
        text description "nullable"
        varchar pricing_model
        numeric monthly_price
        numeric yearly_price
        numeric price_per_student "nullable"
        numeric price_per_teacher "nullable"
        numeric minimum_monthly_fee
        varchar count_method
        char currency
        integer max_students "nullable"
        integer max_teachers "nullable"
        integer max_branches "nullable"
        bigint storage_limit_mb "nullable"
        integer trial_days
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    school_accounts {
        uuid id PK
        uuid tenant_id FK,UK "ref schools"
        varchar name
        varchar email UK
        varchar phone "nullable"
        varchar password_hash "bcrypt"
        smallint failed_login_count
        timestamptz locked_until "nullable"
        timestamptz last_login_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    school_domains {
        uuid id PK
        uuid tenant_id FK "ref schools"
        varchar domain UK
        varchar domain_type
        boolean is_primary
        varchar verification_status
        varchar verification_token "nullable"
        varchar ssl_status
        timestamptz verified_at "nullable"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    school_schemas {
        uuid id PK
        uuid tenant_id FK, UK "ref schools"
        uuid shared_database_id FK "ref shared_databases"
        varchar schema_name UK
        varchar db_role UK
        varchar credentials_secret_ref
        varchar schema_version "nullable"
        varchar status
        timestamptz provisioned_at "nullable"
        timestamptz last_migrated_at "nullable"
        timestamptz last_backup_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    school_usage {
        uuid id PK
        uuid tenant_id FK "ref schools"
        varchar metric_key
        bigint metric_value
        timestamptz recorded_at
    }
    schools {
        uuid id PK
        varchar school_name
        varchar slug UK
        varchar tenant_code UK "School ID SCH00001"
        varchar contact_email "nullable"
        varchar contact_phone "nullable"
        text address "nullable"
        varchar city "nullable"
        integer estimated_students "nullable"
        varchar status "pending active inactive rejected"
        text status_reason "nullable"
        timestamptz status_changed_at "nullable"
        uuid status_changed_by FK "ref admins"
        timestamptz approved_at "nullable"
        uuid approved_by FK "ref admins"
        varchar onboarding_status
        varchar timezone
        char currency
        varchar default_language
        timestamptz suspended_at "nullable"
        text suspension_reason "nullable"
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    settings {
        uuid id PK
        varchar setting_key UK
        text setting_value "nullable"
        varchar value_type
        text description "nullable"
        uuid updated_by FK "ref admins"
        timestamptz created_at
        timestamptz updated_at
    }
    setup_jobs {
        uuid id PK
        uuid tenant_id FK "ref schools"
        varchar operation
        varchar target_schema_version "nullable"
        jsonb payload
        varchar status
        uuid requested_by FK "ref admins"
        timestamptz started_at "nullable"
        timestamptz completed_at "nullable"
        text error_message "nullable"
        integer retry_count
        timestamptz created_at
        timestamptz updated_at
    }
    shared_databases {
        uuid id PK
        varchar database_name
        varchar database_host
        integer database_port
        integer max_schools
        varchar admin_secret_ref
        varchar status
        text notes "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    subscriptions {
        uuid id PK
        uuid tenant_id FK "ref schools"
        uuid plan_id FK "ref plans"
        varchar billing_cycle
        date start_date
        date end_date "nullable"
        timestamptz trial_ends_at "nullable"
        timestamptz grace_period_ends_at "nullable"
        varchar status
        varchar pricing_model
        numeric monthly_price
        numeric yearly_price
        numeric price_per_student "nullable"
        numeric price_per_teacher "nullable"
        numeric minimum_monthly_fee
        varchar count_method
        boolean auto_renew
        uuid request_ticket_id FK "ref tickets"
        uuid activated_by FK "ref admins"
        timestamptz activated_at "nullable"
        text activation_notes "nullable"
        timestamptz cancelled_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    ticket_messages {
        uuid id PK
        uuid ticket_id FK "ref tickets"
        varchar sender_type
        uuid sender_id FK "ref admins"
        uuid sender_tenant_user_id "nullable"
        text message
        text attachment_path "nullable"
        boolean is_internal_note
        timestamptz created_at
    }
    tickets {
        uuid id PK
        varchar ticket_number UK
        uuid tenant_id FK "ref schools"
        uuid opened_by_tenant_user_id "nullable"
        varchar opened_by_name "nullable"
        varchar opened_by_email "nullable"
        varchar subject
        text description
        varchar category "nullable"
        varchar priority
        varchar status
        uuid assigned_to FK "ref admins"
        timestamptz resolved_at "nullable"
        timestamptz closed_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    webhooks {
        uuid id PK
        varchar provider
        varchar event_id
        varchar event_type "nullable"
        jsonb payload
        boolean signature_valid "nullable"
        varchar status
        text error_message "nullable"
        timestamptz received_at
        timestamptz processed_at "nullable"
    }
    admins |o--o{ admin_logins : "user_id"
    admins ||--o{ admin_otp_codes : "user_id"
    admin_permissions ||--o{ admin_role_permissions : "permission_id"
    admin_roles ||--o{ admin_role_permissions : "role_id"
    admins ||--o{ admin_sessions : "user_id"
    admins |o--o{ admin_user_roles : "assigned_by"
    admin_roles ||--o{ admin_user_roles : "role_id"
    admins ||--o{ admin_user_roles : "user_id"
    admins |o--o{ announcements : "created_by"
    admins |o--o{ audit_logs : "actor_id"
    schools |o--o{ audit_logs : "tenant_id"
    schools ||--o{ backups : "tenant_id"
    admins |o--o{ backups : "triggered_by"
    invoices ||--o{ invoice_lines : "invoice_id"
    subscriptions ||--o{ invoices : "subscription_id, tenant_id"
    schools ||--o{ invoices : "tenant_id"
    admins ||--o{ notifications : "recipient_id"
    invoices ||--o{ payments : "invoice_id"
    admins |o--o{ payments : "recorded_by"
    admins |o--o{ payments : "verified_by"
    plans ||--o{ plan_features : "plan_id"
    schools ||--o| school_accounts : "tenant_id"
    admins |o--o{ schools : "approved_by"
    admins |o--o{ schools : "status_changed_by"
    schools ||--o{ school_domains : "tenant_id"
    shared_databases ||--o{ school_schemas : "shared_database_id"
    schools ||--o| school_schemas : "tenant_id"
    schools ||--o{ school_usage : "tenant_id"
    admins |o--o{ settings : "updated_by"
    admins |o--o{ setup_jobs : "requested_by"
    schools ||--o{ setup_jobs : "tenant_id"
    admins |o--o{ subscriptions : "activated_by"
    plans ||--o{ subscriptions : "plan_id"
    tickets |o--o{ subscriptions : "request_ticket_id"
    schools ||--o{ subscriptions : "tenant_id"
    admins |o--o{ ticket_messages : "sender_id"
    tickets ||--o{ ticket_messages : "ticket_id"
    admins |o--o{ tickets : "assigned_to"
    schools ||--o{ tickets : "tenant_id"
```

## platform-identity-access

**Platform identity access** - `admins`, `admin_roles`, `admin_permissions`, `admin_role_permissions`, `admin_user_roles`, `admin_sessions`, `admin_otp_codes`, `admin_logins`.

```mermaid
erDiagram
    admins {
        uuid id PK
        varchar name
        varchar email
        varchar phone "nullable"
        varchar password_hash
        varchar status
        boolean two_factor_enabled
        smallint failed_login_count
        timestamptz locked_until "nullable"
        timestamptz email_verified_at "nullable"
        timestamptz last_login_at "nullable"
        timestamptz password_changed_at "nullable"
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    admin_roles {
        uuid id PK
        varchar name
        varchar slug UK
        text description "nullable"
        boolean is_system
        timestamptz created_at
        timestamptz updated_at
    }
    admin_permissions {
        uuid id PK
        varchar module
        varchar permission_key UK
        varchar name
        text description "nullable"
        timestamptz created_at
    }
    admin_role_permissions {
        uuid id PK
        uuid role_id FK "ref admin_roles"
        uuid permission_id FK "ref admin_permissions"
        timestamptz created_at
    }
    admin_user_roles {
        uuid id PK
        uuid user_id FK "ref admins"
        uuid role_id FK "ref admin_roles"
        uuid assigned_by FK "ref admins"
        timestamptz assigned_at
    }
    admin_sessions {
        uuid id PK
        uuid user_id FK "ref admins"
        varchar session_token_hash UK
        inet ip_address "nullable"
        text user_agent "nullable"
        timestamptz created_at
        timestamptz last_seen_at "nullable"
        timestamptz expires_at
        timestamptz revoked_at "nullable"
    }
    admin_otp_codes {
        uuid id PK
        uuid user_id FK "ref admins"
        varchar purpose
        varchar token_hash UK
        timestamptz expires_at
        timestamptz consumed_at "nullable"
        timestamptz created_at
    }
    admin_logins {
        uuid id PK
        uuid user_id FK "ref admins"
        varchar attempted_email "nullable"
        inet ip_address "nullable"
        text user_agent "nullable"
        varchar status
        varchar failure_reason "nullable"
        timestamptz logged_at
    }
    admins |o--o{ admin_logins : "user_id"
    admins ||--o{ admin_otp_codes : "user_id"
    admin_permissions ||--o{ admin_role_permissions : "permission_id"
    admin_roles ||--o{ admin_role_permissions : "role_id"
    admins ||--o{ admin_sessions : "user_id"
    admins |o--o{ admin_user_roles : "assigned_by"
    admin_roles ||--o{ admin_user_roles : "role_id"
    admins ||--o{ admin_user_roles : "user_id"
```

## tenant-registry

**Tenant registry** - `schools`, `school_accounts`, `school_domains`, `shared_databases`, `school_schemas`, `setup_jobs`, `school_usage`, `backups`.
Tables from other modules are shown with their key only: `admins`.

```mermaid
erDiagram
    schools {
        uuid id PK
        varchar school_name
        varchar slug UK
        varchar tenant_code UK "School ID SCH00001"
        varchar contact_email "nullable"
        varchar contact_phone "nullable"
        text address "nullable"
        varchar city "nullable"
        integer estimated_students "nullable"
        varchar status "pending active inactive rejected"
        text status_reason "nullable"
        timestamptz status_changed_at "nullable"
        uuid status_changed_by FK "ref admins"
        timestamptz approved_at "nullable"
        uuid approved_by FK "ref admins"
        varchar onboarding_status
        varchar timezone
        char currency
        varchar default_language
        timestamptz suspended_at "nullable"
        text suspension_reason "nullable"
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    school_accounts {
        uuid id PK
        uuid tenant_id FK,UK "ref schools"
        varchar name
        varchar email UK
        varchar phone "nullable"
        varchar password_hash "bcrypt"
        smallint failed_login_count
        timestamptz locked_until "nullable"
        timestamptz last_login_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    school_domains {
        uuid id PK
        uuid tenant_id FK "ref schools"
        varchar domain UK
        varchar domain_type
        boolean is_primary
        varchar verification_status
        varchar verification_token "nullable"
        varchar ssl_status
        timestamptz verified_at "nullable"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    shared_databases {
        uuid id PK
        varchar database_name
        varchar database_host
        integer database_port
        integer max_schools
        varchar admin_secret_ref
        varchar status
        text notes "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    school_schemas {
        uuid id PK
        uuid tenant_id FK, UK "ref schools"
        uuid shared_database_id FK "ref shared_databases"
        varchar schema_name UK
        varchar db_role UK
        varchar credentials_secret_ref
        varchar schema_version "nullable"
        varchar status
        timestamptz provisioned_at "nullable"
        timestamptz last_migrated_at "nullable"
        timestamptz last_backup_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    setup_jobs {
        uuid id PK
        uuid tenant_id FK "ref schools"
        varchar operation
        varchar target_schema_version "nullable"
        jsonb payload
        varchar status
        uuid requested_by FK "ref admins"
        timestamptz started_at "nullable"
        timestamptz completed_at "nullable"
        text error_message "nullable"
        integer retry_count
        timestamptz created_at
        timestamptz updated_at
    }
    school_usage {
        uuid id PK
        uuid tenant_id FK "ref schools"
        varchar metric_key
        bigint metric_value
        timestamptz recorded_at
    }
    backups {
        uuid id PK
        uuid tenant_id FK "ref schools"
        varchar backup_type
        text storage_path "nullable"
        bigint file_size "nullable"
        varchar checksum "nullable"
        varchar status
        uuid triggered_by FK "ref admins"
        timestamptz started_at "nullable"
        timestamptz completed_at "nullable"
        timestamptz expires_at "nullable"
        timestamptz created_at
    }
    admins {
        uuid id PK
    }
    schools ||--o{ backups : "tenant_id"
    admins |o--o{ backups : "triggered_by"
    schools ||--o| school_accounts : "tenant_id"
    admins |o--o{ schools : "approved_by"
    admins |o--o{ schools : "status_changed_by"
    schools ||--o{ school_domains : "tenant_id"
    shared_databases ||--o{ school_schemas : "shared_database_id"
    schools ||--o| school_schemas : "tenant_id"
    schools ||--o{ school_usage : "tenant_id"
    admins |o--o{ setup_jobs : "requested_by"
    schools ||--o{ setup_jobs : "tenant_id"
```

## subscriptions-billing

**Subscriptions billing** - `plans`, `plan_features`, `subscriptions`, `invoices`, `invoice_lines`, `payments`.
Tables from other modules are shown with their key only: `schools`, `admins`, `tickets`.

```mermaid
erDiagram
    plans {
        uuid id PK
        varchar name
        varchar slug UK
        text description "nullable"
        varchar pricing_model
        numeric monthly_price
        numeric yearly_price
        numeric price_per_student "nullable"
        numeric price_per_teacher "nullable"
        numeric minimum_monthly_fee
        varchar count_method
        char currency
        integer max_students "nullable"
        integer max_teachers "nullable"
        integer max_branches "nullable"
        bigint storage_limit_mb "nullable"
        integer trial_days
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    plan_features {
        uuid id PK
        uuid plan_id FK "ref plans"
        varchar feature_key
        boolean is_enabled
        integer limit_value "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    subscriptions {
        uuid id PK
        uuid tenant_id FK "ref schools"
        uuid plan_id FK "ref plans"
        varchar billing_cycle
        date start_date
        date end_date "nullable"
        timestamptz trial_ends_at "nullable"
        timestamptz grace_period_ends_at "nullable"
        varchar status
        varchar pricing_model
        numeric monthly_price
        numeric yearly_price
        numeric price_per_student "nullable"
        numeric price_per_teacher "nullable"
        numeric minimum_monthly_fee
        varchar count_method
        boolean auto_renew
        uuid request_ticket_id FK "ref tickets"
        uuid activated_by FK "ref admins"
        timestamptz activated_at "nullable"
        text activation_notes "nullable"
        timestamptz cancelled_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    invoices {
        uuid id PK
        uuid tenant_id FK "ref schools, subscriptions"
        uuid subscription_id FK "ref subscriptions"
        varchar invoice_number UK
        date period_start "nullable"
        date period_end "nullable"
        char currency
        numeric subtotal
        numeric tax_amount
        numeric discount_amount
        numeric total_amount "nullable"
        date issue_date
        date due_date
        varchar status
        timestamptz paid_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    invoice_lines {
        uuid id PK
        uuid invoice_id FK "ref invoices"
        varchar line_type
        varchar description
        integer quantity
        numeric unit_price
        numeric amount "nullable"
        timestamptz created_at
    }
    payments {
        uuid id PK
        uuid invoice_id FK "ref invoices"
        numeric amount
        char currency
        varchar payment_method
        varchar transaction_reference "nullable"
        varchar provider_reference "nullable"
        varchar status
        timestamptz paid_at "nullable"
        text proof_file_path "nullable"
        text notes "nullable"
        uuid recorded_by FK "ref admins"
        uuid verified_by FK "ref admins"
        timestamptz verified_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    schools {
        uuid id PK
    }
    admins {
        uuid id PK
    }
    tickets {
        uuid id PK
    }
    invoices ||--o{ invoice_lines : "invoice_id"
    subscriptions ||--o{ invoices : "subscription_id, tenant_id"
    schools ||--o{ invoices : "tenant_id"
    invoices ||--o{ payments : "invoice_id"
    admins |o--o{ payments : "recorded_by"
    admins |o--o{ payments : "verified_by"
    plans ||--o{ plan_features : "plan_id"
    admins |o--o{ subscriptions : "activated_by"
    plans ||--o{ subscriptions : "plan_id"
    tickets |o--o{ subscriptions : "request_ticket_id"
    schools ||--o{ subscriptions : "tenant_id"
```

## platform-operations

**Platform operations** - `settings`, `notifications`, `announcements`, `tickets`, `ticket_messages`, `audit_logs`, `webhooks`, `integrations`.
Tables from other modules are shown with their key only: `admins`, `schools`.

```mermaid
erDiagram
    settings {
        uuid id PK
        varchar setting_key UK
        text setting_value "nullable"
        varchar value_type
        text description "nullable"
        uuid updated_by FK "ref admins"
        timestamptz created_at
        timestamptz updated_at
    }
    notifications {
        uuid id PK
        uuid recipient_id FK "ref admins"
        varchar title
        text message
        varchar channel
        varchar status
        timestamptz sent_at "nullable"
        timestamptz read_at "nullable"
        timestamptz created_at
    }
    announcements {
        uuid id PK
        varchar title
        text content
        varchar target_type
        jsonb target_filter
        timestamptz publish_at
        timestamptz expires_at "nullable"
        varchar status
        uuid created_by FK "ref admins"
        timestamptz created_at
        timestamptz updated_at
    }
    tickets {
        uuid id PK
        varchar ticket_number UK
        uuid tenant_id FK "ref schools"
        uuid opened_by_tenant_user_id "nullable"
        varchar opened_by_name "nullable"
        varchar opened_by_email "nullable"
        varchar subject
        text description
        varchar category "nullable"
        varchar priority
        varchar status
        uuid assigned_to FK "ref admins"
        timestamptz resolved_at "nullable"
        timestamptz closed_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    ticket_messages {
        uuid id PK
        uuid ticket_id FK "ref tickets"
        varchar sender_type
        uuid sender_id FK "ref admins"
        uuid sender_tenant_user_id "nullable"
        text message
        text attachment_path "nullable"
        boolean is_internal_note
        timestamptz created_at
    }
    audit_logs {
        uuid id PK
        uuid tenant_id FK "ref schools"
        uuid actor_id FK "ref admins"
        varchar action
        varchar entity_type
        uuid entity_id "nullable"
        jsonb old_values "nullable"
        jsonb new_values "nullable"
        jsonb metadata
        inet ip_address "nullable"
        text user_agent "nullable"
        timestamptz created_at
    }
    webhooks {
        uuid id PK
        varchar provider
        varchar event_id
        varchar event_type "nullable"
        jsonb payload
        boolean signature_valid "nullable"
        varchar status
        text error_message "nullable"
        timestamptz received_at
        timestamptz processed_at "nullable"
    }
    integrations {
        uuid id PK
        varchar provider
        varchar integration_type
        jsonb configuration
        varchar configuration_secret_ref "nullable"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    admins {
        uuid id PK
    }
    schools {
        uuid id PK
    }
    admins |o--o{ announcements : "created_by"
    admins |o--o{ audit_logs : "actor_id"
    schools |o--o{ audit_logs : "tenant_id"
    admins ||--o{ notifications : "recipient_id"
    admins |o--o{ settings : "updated_by"
    admins |o--o{ ticket_messages : "sender_id"
    tickets ||--o{ ticket_messages : "ticket_id"
    admins |o--o{ tickets : "assigned_to"
    schools ||--o{ tickets : "tenant_id"
```
