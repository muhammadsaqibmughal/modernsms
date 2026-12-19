# Tenant (school schema) — table documentation

> Generated from the executed schema (PostgreSQL catalog).
> Hand-written context is in the README and the reports folder.

One PostgreSQL schema per school (`school_<code>`) inside a shared database, created from `tenant_schema.sql`. There is no `school_id` column: every row belongs to the school that owns the schema, and every UNIQUE constraint is therefore per school. Functions are pinned to the school's schema.

**Tables:** 145 · **Views:** 10 · **Functions:** 21 · **Foreign keys:** 303

## Contents

- **schema_versioning**: [migrations](#migrations)
- **users**: [users](#users), [files](#files)
- **school_profile_branding_settings_branches**: [school](#school), [branding](#branding), [app_settings](#app_settings), [settings](#settings), [app_features](#app_features), [branches](#branches), [departments](#departments)
- **roles_permissions_access**: [roles](#roles), [permissions](#permissions), [role_permissions](#role_permissions), [user_roles](#user_roles), [user_permissions](#user_permissions), [user_branches](#user_branches), [devices](#devices), [login_sessions](#login_sessions), [otp_codes](#otp_codes)
- **employees**: [employees](#employees), [teachers](#teachers), [employee_documents](#employee_documents), [leave_types](#leave_types), [leaves](#leaves), [staff_attendance](#staff_attendance), [appraisals](#appraisals), [emergency_contacts](#emergency_contacts)
- **academics**: [sessions](#sessions), [terms](#terms), [classes](#classes), [sections](#sections), [subjects](#subjects), [class_subjects](#class_subjects), [teacher_subjects](#teacher_subjects), [calendar_events](#calendar_events), [holidays](#holidays), [syllabus](#syllabus), [topics](#topics), [lesson_plans](#lesson_plans)
- **students_and_parents**: [students](#students), [student_profiles](#student_profiles), [parents](#parents), [guardians](#guardians), [admissions](#admissions), [enrollments](#enrollments), [promotions](#promotions), [transfers](#transfers), [student_status_history](#student_status_history), [student_documents](#student_documents)
- **staff_task_delegation**: [staff_tasks](#staff_tasks), [delegated_actions](#delegated_actions)
- **attendance**: [attendance_sheets](#attendance_sheets), [attendance](#attendance), [attendance_periods](#attendance_periods), [period_attendance](#period_attendance), [attendance_corrections](#attendance_corrections)
- **timetable**: [rooms](#rooms), [timetables](#timetables), [timetable_slots](#timetable_slots), [substitutions](#substitutions), [timetable_history](#timetable_history)
- **homework_and_assignments**: [homework](#homework), [homework_files](#homework_files), [assignments](#assignments), [submissions](#submissions), [submission_files](#submission_files), [grades](#grades)
- **examinations_and_results**: [grading_scales](#grading_scales), [grade_bands](#grade_bands), [exams](#exams), [exam_classes](#exam_classes), [exam_papers](#exam_papers), [exam_schedules](#exam_schedules), [exam_registrations](#exam_registrations), [marks](#marks), [report_cards](#report_cards), [published_results](#published_results)
- **fees**: [fee_heads](#fee_heads), [fee_structures](#fee_structures), [fee_items](#fee_items), [student_fees](#student_fees), [invoices](#invoices), [invoice_items](#invoice_items), [payments](#payments), [payment_allocations](#payment_allocations), [discounts](#discounts), [invoice_adjustments](#invoice_adjustments), [refunds](#refunds), [online_payments](#online_payments), [payment_reminders](#payment_reminders), [receipt_templates](#receipt_templates)
- **accounting**: [accounts](#accounts), [accounting_periods](#accounting_periods), [journal_entries](#journal_entries), [journal_lines](#journal_lines), [expense_categories](#expense_categories), [expenses](#expenses), [transactions](#transactions)
- **hr_and_payroll**: [salaries](#salaries), [salary_components](#salary_components), [salary_items](#salary_items), [payroll_runs](#payroll_runs), [payslips](#payslips), [payslip_adjustments](#payslip_adjustments), [salary_payments](#salary_payments), [leave_balances](#leave_balances), [payslip_files](#payslip_files)
- **communication_and_notifications**: [announcements](#announcements), [announcement_recipients](#announcement_recipients), [notifications](#notifications), [notification_templates](#notification_templates), [notification_preferences](#notification_preferences), [delivery_logs](#delivery_logs), [conversations](#conversations), [conversation_members](#conversation_members), [messages](#messages)
- **parent_teacher_app_support**: [leave_requests](#leave_requests), [user_preferences](#user_preferences)
- **library**: [book_categories](#book_categories), [books](#books), [book_copies](#book_copies), [book_loans](#book_loans), [book_returns](#book_returns)
- **transport**: [vehicles](#vehicles), [drivers](#drivers), [routes](#routes), [route_stops](#route_stops), [student_transport](#student_transport), [vehicle_maintenance](#vehicle_maintenance), [gps_logs](#gps_logs)
- **inventory_and_procurement**: [item_categories](#item_categories), [items](#items), [suppliers](#suppliers), [purchase_orders](#purchase_orders), [purchase_order_items](#purchase_order_items), [stores](#stores), [stock_movements](#stock_movements), [assets](#assets), [asset_assignments](#asset_assignments)
- **audit_integrations_privacy**: [audit_logs](#audit_logs), [integrations](#integrations), [webhooks](#webhooks), [exports](#exports), [consents](#consents), [retention_rules](#retention_rules)

## accounting_periods

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `accounting_periods` |
| Purpose | Financial periods (usually months). Posting into closed/locked periods is blocked by trigger. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(50) | NOT NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NOT NULL |  |  |
| `status` | varchar(10) | NOT NULL | `'open'::character varying` |  |
| `closed_by` | uuid | NULL |  |  |
| `closed_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_accounting_periods_closed_by` | closed_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `journal_entries`.accounting_period_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_accounting_periods_name` | `btree (name)` (unique) |
| `uq_accounting_periods_start` | `btree (start_date)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_accounting_periods_dates` | `CHECK ((end_date >= start_date))` |
| `ck_accounting_periods_status` | `CHECK (((status)::text = ANY ((ARRAY['open'::character varying, 'closed'::character varying, 'locked'::character varying])::text[])))` |
| `uq_accounting_periods_name` | `UNIQUE (name)` |
| `uq_accounting_periods_start` | `UNIQUE (start_date)` |

---

## accounts

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `accounts` |
| Purpose | Chart of accounts (self-referencing hierarchy). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `account_code` | varchar(20) | NOT NULL |  |  |
| `account_name` | varchar(150) | NOT NULL |  |  |
| `account_type` | varchar(10) | NOT NULL |  |  |
| `parent_account_id` | uuid | NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_accounts_parent` | parent_account_id | `accounts`(id) | 0..1:N (optional one-to-many) | RESTRICT |

**Referenced by:** `accounts`.parent_account_id, `expense_categories`.account_id, `fee_heads`.account_id, `journal_lines`.account_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_accounts_parent` | `btree (parent_account_id)` |
| `uq_accounts_code` | `btree (account_code)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_accounts_not_self` | `CHECK (((parent_account_id IS NULL) OR (parent_account_id <> id)))` |
| `ck_accounts_type` | `CHECK (((account_type)::text = ANY ((ARRAY['asset'::character varying, 'liability'::character varying, 'equity'::character varying, 'income'::character varying, 'expense'::character varying])::text[])))` |
| `uq_accounts_code` | `UNIQUE (account_code)` |

**Triggers**: `trg_accounts_updated_at` → `set_updated_at()`

---

## admissions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `admissions` |
| Purpose | Admission pipeline. student_id is set when the applicant is admitted (Student -> Applications 1:N history). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `application_number` | varchar(30) | NOT NULL |  |  |
| `session_id` | uuid | NULL |  |  |
| `student_name` | varchar(200) | NOT NULL |  |  |
| `date_of_birth` | date | NOT NULL |  |  |
| `gender` | varchar(10) | NOT NULL |  |  |
| `guardian_name` | varchar(150) | NOT NULL |  |  |
| `guardian_phone` | varchar(20) | NOT NULL |  |  |
| `guardian_email` | varchar(255) | NULL |  |  |
| `requested_class_id` | uuid | NOT NULL |  |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `application_date` | date | NOT NULL | `CURRENT_DATE` |  |
| `status` | varchar(20) | NOT NULL | `'submitted'::character varying` |  |
| `student_id` | uuid | NULL |  |  |
| `reviewed_by` | uuid | NULL |  |  |
| `reviewed_at` | timestamptz | NULL |  |  |
| `remarks` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_admissions_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_admissions_class` | requested_class_id, branch_id | `classes`(id, branch_id) | 1:N (one-to-many) | RESTRICT |
| `fk_admissions_reviewed_by` | reviewed_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_admissions_session` | session_id | `sessions`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_admissions_student` | student_id | `students`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_admissions_phone` | `btree (guardian_phone)` |
| `ix_admissions_status` | `btree (branch_id, status, application_date)` |
| `ix_admissions_student` | `btree (student_id)` |
| `uq_admissions_number` | `btree (application_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_admissions_admitted` | `CHECK ((((status)::text <> 'admitted'::text) OR (student_id IS NOT NULL)))` |
| `ck_admissions_gender` | `CHECK (((gender)::text = ANY ((ARRAY['male'::character varying, 'female'::character varying, 'other'::character varying])::text[])))` |
| `ck_admissions_status` | `CHECK (((status)::text = ANY ((ARRAY['submitted'::character varying, 'under_review'::character varying, 'test_scheduled'::character varying, 'approved'::character varying, 'rejected'::character varying, 'waitlisted'::character varying, 'admitted'::character varying, 'withdrawn'::character varying])::text[])))` |
| `uq_admissions_number` | `UNIQUE (application_number)` |

**Triggers**: `trg_admissions_updated_at` → `set_updated_at()`

---

## announcement_recipients

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `announcement_recipients` |
| Purpose | Per-user delivery and read receipt of an announcement. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `announcements` and `users` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `announcement_id` | uuid | NOT NULL |  |  |
| `user_id` | uuid | NOT NULL |  |  |
| `read_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_announcement_recipients_announcement` | announcement_id | `announcements`(id) | 1:N (one-to-many) | CASCADE |
| `fk_announcement_recipients_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_announcement_recipients_user` | `btree (user_id, read_at)` |
| `uq_announcement_recipients` | `btree (announcement_id, user_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_announcement_recipients` | `UNIQUE (announcement_id, user_id)` |

---

## announcements

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `announcements` |
| Purpose | School notices. Recipients are materialised into announcement_recipients at publish time. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `title` | varchar(200) | NOT NULL |  |  |
| `message` | text | NOT NULL |  |  |
| `announcement_type` | varchar(20) | NOT NULL | `'general'::character varying` |  |
| `target_audience` | varchar(20) | NOT NULL |  |  |
| `target_filter` | jsonb | NOT NULL | `'{}'::jsonb` | NEW. e.g. {"class_ids":[...]} / {"section_ids":[...]} for class/section/custom audiences. |
| `branch_id` | uuid | NULL |  |  |
| `session_id` | uuid | NULL |  |  |
| `publish_at` | timestamptz | NOT NULL | `now()` |  |
| `expires_at` | timestamptz | NULL |  |  |
| `created_by` | uuid | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_announcements_branch` | branch_id | `branches`(id) | 0..1:N (optional one-to-many) | CASCADE |
| `fk_announcements_created_by` | created_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_announcements_session` | session_id | `sessions`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `announcement_recipients`.announcement_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_announcements_publish` | `btree (status, publish_at DESC)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_announcements_audience` | `CHECK (((target_audience)::text = ANY ((ARRAY['everyone'::character varying, 'staff'::character varying, 'teachers'::character varying, 'parents'::character varying, 'class'::character varying, 'section'::character varying, 'custom'::character varying])::text[])))` |
| `ck_announcements_dates` | `CHECK (((expires_at IS NULL) OR (expires_at > publish_at)))` |
| `ck_announcements_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'scheduled'::character varying, 'published'::character varying, 'expired'::character varying, 'cancelled'::character varying])::text[])))` |
| `ck_announcements_type` | `CHECK (((announcement_type)::text = ANY ((ARRAY['general'::character varying, 'academic'::character varying, 'event'::character varying, 'holiday'::character varying, 'emergency'::character varying, 'fee'::character varying, 'exam'::character varying])::text[])))` |

**Triggers**: `trg_announcements_updated_at` → `set_updated_at()`

---

## app_features

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `app_features` |
| Purpose | Feature toggles of the parent and teacher apps (view_results, pay_fees, mark_attendance ...). Views parent_app_settings / teacher_app_settings keep the original names. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `app_type` | varchar(10) | NOT NULL |  |  |
| `feature_key` | varchar(100) | NOT NULL |  |  |
| `is_enabled` | boolean | NOT NULL | `true` |  |
| `configuration` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `updated_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_app_features_updated_by` | updated_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `uq_app_features` | `btree (app_type, feature_key)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_app_features_app` | `CHECK (((app_type)::text = ANY ((ARRAY['parent'::character varying, 'teacher'::character varying])::text[])))` |
| `uq_app_features` | `UNIQUE (app_type, feature_key)` |

**Triggers**: `trg_app_features_updated_at` → `set_updated_at()`

---

## app_settings

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `app_settings` |
| Purpose | Per-application presentation settings (admin/teacher/parent). One row per app_type. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `app_type` | varchar(10) | NOT NULL |  |  |
| `app_display_name` | varchar(100) | NOT NULL |  |  |
| `app_logo` | text | NULL |  |  |
| `splash_screen_image` | text | NULL |  |  |
| `welcome_message` | text | NULL |  |  |
| `primary_color` | varchar(9) | NULL |  |  |
| `secondary_color` | varchar(9) | NULL |  |  |
| `support_email` | varchar(255) | NULL |  |  |
| `support_phone` | varchar(20) | NULL |  |  |
| `enable_push_notifications` | boolean | NOT NULL | `true` |  |
| `enable_in_app_messaging` | boolean | NOT NULL | `true` |  |
| `configuration` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `updated_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_app_settings_updated_by` | updated_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `uq_app_settings_app` | `btree (app_type)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_app_settings_app` | `CHECK (((app_type)::text = ANY ((ARRAY['admin'::character varying, 'teacher'::character varying, 'parent'::character varying])::text[])))` |
| `uq_app_settings_app` | `UNIQUE (app_type)` |

**Triggers**: `trg_app_settings_updated_at` → `set_updated_at()`

---

## appraisals

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `appraisals` |
| Purpose | Periodic appraisals (rating 0-10 scale; UI may map to 1-5). |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `employees` and `users` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `reviewer_id` | uuid | NOT NULL |  |  |
| `review_period` | varchar(30) | NOT NULL |  |  |
| `rating` | numeric(3,1) | NOT NULL |  |  |
| `comments` | text | NULL |  |  |
| `review_date` | date | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_appraisals_employee` | employee_id | `employees`(id) | 1:N (one-to-many) | CASCADE |
| `fk_appraisals_reviewer` | reviewer_id | `users`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `uq_appraisals` | `btree (employee_id, review_period, reviewer_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_appraisals_rating` | `CHECK (((rating >= (0)::numeric) AND (rating <= (10)::numeric)))` |
| `uq_appraisals` | `UNIQUE (employee_id, review_period, reviewer_id)` |

---

## asset_assignments

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `asset_assignments` |
| Purpose | Custody of an asset by an employee over time (one open assignment per asset). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `asset_id` | uuid | NOT NULL |  |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `assigned_date` | date | NOT NULL |  |  |
| `returned_date` | date | NULL |  |  |
| `assigned_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_asset_assignments_asset` | asset_id | `assets`(id) | 1:N (one-to-many) — at most one child where (returned_date IS NULL) | RESTRICT |
| `fk_asset_assignments_assigned_by` | assigned_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_asset_assignments_employee` | employee_id | `employees`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_asset_assignments_employee` | `btree (employee_id)` |
| `uq_asset_assignments_open` | `btree (asset_id) WHERE (returned_date IS NULL)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_asset_assignments_dates` | `CHECK (((returned_date IS NULL) OR (returned_date >= assigned_date)))` |

---

## assets

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `assets` |
| Purpose | Fixed assets (computers, projectors, furniture ...). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `asset_code` | varchar(30) | NOT NULL |  |  |
| `name` | varchar(150) | NOT NULL |  |  |
| `category_id` | uuid | NOT NULL |  |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `purchase_date` | date | NULL |  |  |
| `purchase_cost` | numeric(12,2) | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'in_use'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_assets_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_assets_category` | category_id | `item_categories`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `asset_assignments`.asset_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_assets_branch` | `btree (branch_id, status)` |
| `uq_assets_code` | `btree (asset_code)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_assets_cost` | `CHECK (((purchase_cost IS NULL) OR (purchase_cost >= (0)::numeric)))` |
| `ck_assets_status` | `CHECK (((status)::text = ANY ((ARRAY['in_use'::character varying, 'in_store'::character varying, 'under_repair'::character varying, 'disposed'::character varying, 'lost'::character varying])::text[])))` |
| `uq_assets_code` | `UNIQUE (asset_code)` |

**Triggers**: `trg_assets_updated_at` → `set_updated_at()`

---

## assignments

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `assignments` |
| Purpose | Gradable task(s) attached to homework (1:N allowed for multiple assessment tasks). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `homework_id` | uuid | NOT NULL |  |  |
| `total_marks` | numeric(6,2) | NOT NULL |  |  |
| `submission_type` | varchar(10) | NOT NULL | `'online'::character varying` |  |
| `allow_late_submission` | boolean | NOT NULL | `false` |  |
| `instructions` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_assignments_homework` | homework_id | `homework`(id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `submissions`.assignment_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_assignments_homework` | `btree (homework_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_assignments_marks` | `CHECK ((total_marks > (0)::numeric))` |
| `ck_assignments_type` | `CHECK (((submission_type)::text = ANY ((ARRAY['online'::character varying, 'offline'::character varying, 'both'::character varying])::text[])))` |

**Triggers**: `trg_assignments_updated_at` → `set_updated_at()`

---

## attendance

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `attendance` |
| Purpose | Daily attendance mark per student. UNIQUE(enrollment_id, attendance_date) prevents duplicates. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `attendance_sheet_id` | uuid | NOT NULL |  |  |
| `attendance_date` | date | NOT NULL |  | Copied from the session; composite FK (attendance_sheet_id, attendance_date) keeps it identical. |
| `student_id` | uuid | NOT NULL |  |  |
| `enrollment_id` | uuid | NOT NULL |  |  |
| `status` | varchar(10) | NOT NULL |  |  |
| `arrival_time` | time | NULL |  |  |
| `remarks` | text | NULL |  |  |
| `marked_by` | uuid | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_attendance_enrollment` | enrollment_id, student_id | `enrollments`(id, student_id) | 1:N (one-to-many) | RESTRICT |
| `fk_attendance_marked_by` | marked_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_attendance_session` | attendance_sheet_id, attendance_date | `attendance_sheets`(id, attendance_date) | 1:N (one-to-many) | CASCADE |
| `fk_attendance_student` | student_id | `students`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `attendance_corrections`.attendance_id, `period_attendance`.attendance_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_attendance_student` | `btree (student_id, attendance_date DESC)` |
| `uq_attendance_enrollment_date` | `btree (enrollment_id, attendance_date)` (unique) |
| `uq_attendance_session` | `btree (attendance_sheet_id, enrollment_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_attendance_status` | `CHECK (((status)::text = ANY ((ARRAY['present'::character varying, 'absent'::character varying, 'late'::character varying, 'leave'::character varying, 'half_day'::character varying])::text[])))` |
| `uq_attendance_enrollment_date` | `UNIQUE (enrollment_id, attendance_date)` |
| `uq_attendance_session` | `UNIQUE (attendance_sheet_id, enrollment_id)` |

**Triggers**: `trg_attendance_updated_at` → `set_updated_at()`

---

## attendance_corrections

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `attendance_corrections` |
| Purpose | Approval workflow for changing submitted attendance. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `attendance_id` | uuid | NOT NULL |  |  |
| `requested_by` | uuid | NOT NULL |  |  |
| `old_status` | varchar(10) | NOT NULL |  |  |
| `requested_status` | varchar(10) | NOT NULL |  |  |
| `reason` | text | NOT NULL |  |  |
| `approved_by` | uuid | NULL |  |  |
| `decided_at` | timestamptz | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_attendance_corrections_approved_by` | approved_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_attendance_corrections_attendance` | attendance_id | `attendance`(id) | 1:N (one-to-many) | CASCADE |
| `fk_attendance_corrections_requested_by` | requested_by | `users`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_attendance_corrections_attendance` | `btree (attendance_id)` |
| `ix_attendance_corrections_pending` | `btree (status) WHERE ((status)::text = 'pending'::text)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_attendance_corrections_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'approved'::character varying, 'rejected'::character varying])::text[])))` |
| `ck_attendance_corrections_values` | `CHECK ((((old_status)::text = ANY ((ARRAY['present'::character varying, 'absent'::character varying, 'late'::character varying, 'leave'::character varying, 'half_day'::character varying])::text[])) AND ((requested_status)::text = ANY ((ARRAY['present'::character varying, 'absent'::character varying, 'late'::character varying, 'leave'::character varying, 'half_day'::character varying])::text[])) AND ((old_status)::text <> (requested_status)::text)))` |

---

## attendance_periods

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `attendance_periods` |
| Purpose | Periods for period-wise attendance (optional mode). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `class_id` | uuid | NOT NULL |  |  |
| `section_id` | uuid | NOT NULL |  |  |
| `period_name` | varchar(50) | NOT NULL |  |  |
| `sequence` | smallint | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_attendance_periods_class` | class_id | `classes`(id) | 1:N (one-to-many) | CASCADE |
| `fk_attendance_periods_section` | section_id, class_id | `sections`(id, class_id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `period_attendance`.attendance_period_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_attendance_periods` | `btree (section_id, sequence)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_attendance_periods_sequence` | `CHECK ((sequence > 0))` |
| `uq_attendance_periods` | `UNIQUE (section_id, sequence)` |

---

## attendance_sheets

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `attendance_sheets` |
| Purpose | One attendance register per section per day. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `class_id` | uuid | NOT NULL |  |  |
| `section_id` | uuid | NOT NULL |  |  |
| `session_id` | uuid | NOT NULL |  |  |
| `attendance_date` | date | NOT NULL |  |  |
| `marked_by` | uuid | NOT NULL |  |  |
| `submitted_at` | timestamptz | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_attendance_sheets_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_attendance_sheets_class` | class_id, branch_id | `classes`(id, branch_id) | 1:N (one-to-many) | RESTRICT |
| `fk_attendance_sheets_marked_by` | marked_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_attendance_sheets_section` | section_id, class_id | `sections`(id, class_id) | 1:N (one-to-many) | RESTRICT |
| `fk_attendance_sheets_session` | session_id | `sessions`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `attendance`.attendance_sheet_id, attendance_date

**Indexes**

| Name | Definition |
|---|---|
| `ix_attendance_sheets_date` | `btree (attendance_date, branch_id)` |
| `uq_attendance_sheets` | `btree (section_id, attendance_date)` (unique) |
| `uq_attendance_sheets_id_date` | `btree (id, attendance_date)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_attendance_sheets_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'submitted'::character varying, 'locked'::character varying])::text[])))` |
| `ck_attendance_sheets_submitted` | `CHECK ((((status)::text = 'draft'::text) OR (submitted_at IS NOT NULL)))` |
| `uq_attendance_sheets` | `UNIQUE (section_id, attendance_date)` |
| `uq_attendance_sheets_id_date` | `UNIQUE (id, attendance_date)` |

**Triggers**: `trg_attendance_sheets_updated_at` → `set_updated_at()`

---

## audit_logs

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `audit_logs` |
| Purpose | Append-only business audit trail inside the school DB (updates/deletes blocked by trigger). user_id NULL = system job. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NULL |  |  |
| `action` | varchar(50) | NOT NULL |  |  |
| `module` | varchar(50) | NOT NULL |  |  |
| `entity_type` | varchar(60) | NOT NULL |  |  |
| `entity_id` | uuid | NULL |  |  |
| `old_values` | jsonb | NULL |  |  |
| `new_values` | jsonb | NULL |  |  |
| `ip_address` | inet | NULL |  |  |
| `user_agent` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_audit_logs_user` | user_id | `users`(id) | 0..1:N (optional one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_audit_logs_created` | `brin (created_at)` |
| `ix_audit_logs_entity` | `btree (entity_type, entity_id, created_at DESC)` |
| `ix_audit_logs_user` | `btree (user_id, created_at DESC)` |

**Triggers**: `trg_audit_logs_append_only` → `prevent_modification()`

---

## book_categories

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `book_categories` |
| Purpose | Library classification. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `books`.category_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_book_categories_name` | `btree (name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_book_categories_name` | `UNIQUE (name)` |

---

## book_copies

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `book_copies` |
| Purpose | Physical copies identified by accession number. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `book_id` | uuid | NOT NULL |  |  |
| `accession_number` | varchar(30) | NOT NULL |  |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'available'::character varying` |  |
| `acquired_date` | date | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_book_copies_book` | book_id | `books`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_book_copies_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `book_loans`.book_copy_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_book_copies_book` | `btree (book_id, status)` |
| `uq_book_copies_accession` | `btree (accession_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_book_copies_status` | `CHECK (((status)::text = ANY ((ARRAY['available'::character varying, 'issued'::character varying, 'reserved'::character varying, 'lost'::character varying, 'damaged'::character varying, 'withdrawn'::character varying])::text[])))` |
| `uq_book_copies_accession` | `UNIQUE (accession_number)` |

**Triggers**: `trg_book_copies_updated_at` → `set_updated_at()`

---

## book_loans

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `book_loans` |
| Purpose | Loans to exactly one borrower (student XOR employee). One open loan per copy. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `book_copy_id` | uuid | NOT NULL |  |  |
| `student_id` | uuid | NULL |  |  |
| `employee_id` | uuid | NULL |  |  |
| `issued_by` | uuid | NOT NULL |  |  |
| `issue_date` | date | NOT NULL | `CURRENT_DATE` |  |
| `due_date` | date | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'issued'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_book_loans_copy` | book_copy_id | `book_copies`(id) | 1:N (one-to-many) — at most one child where ((status)::text = ANY ((ARRAY['issued'::character varying, 'overdue'::character varying])::text[])) | RESTRICT |
| `fk_book_loans_employee` | employee_id | `employees`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_book_loans_issued_by` | issued_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_book_loans_student` | student_id | `students`(id) | 0..1:N (optional one-to-many) | RESTRICT |

**Referenced by:** `book_returns`.book_loan_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_book_loans_employee` | `btree (employee_id) WHERE (employee_id IS NOT NULL)` |
| `ix_book_loans_student` | `btree (student_id) WHERE (student_id IS NOT NULL)` |
| `uq_book_loans_open_copy` | `btree (book_copy_id) WHERE ((status)::text = ANY ((ARRAY['issued'::character varying, 'overdue'::character varying])::text[]))` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_book_loans_borrower` | `CHECK ((num_nonnulls(student_id, employee_id) = 1))` |
| `ck_book_loans_dates` | `CHECK ((due_date >= issue_date))` |
| `ck_book_loans_status` | `CHECK (((status)::text = ANY ((ARRAY['issued'::character varying, 'returned'::character varying, 'lost'::character varying, 'overdue'::character varying])::text[])))` |

---

## book_returns

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `book_returns` |
| Purpose | Return of a loan (1:0..1). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `book_loan_id` | uuid | NOT NULL |  |  |
| `returned_by` | uuid | NOT NULL |  | Staff user who received the book (interpreted from spec "returned_by"). |
| `return_date` | date | NOT NULL | `CURRENT_DATE` |  |
| `condition` | varchar(20) | NOT NULL | `'good'::character varying` |  |
| `fine_amount` | numeric(12,2) | NOT NULL | `0` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_book_returns_issue` | book_loan_id | `book_loans`(id) | 1:1 (one-to-zero-or-one) | RESTRICT |
| `fk_book_returns_returned_by` | returned_by | `users`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `uq_book_returns_issue` | `btree (book_loan_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_book_returns_condition` | `CHECK (((condition)::text = ANY ((ARRAY['good'::character varying, 'fair'::character varying, 'damaged'::character varying, 'lost'::character varying])::text[])))` |
| `ck_book_returns_fine` | `CHECK ((fine_amount >= (0)::numeric))` |
| `uq_book_returns_issue` | `UNIQUE (book_loan_id)` |

---

## books

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `books` |
| Purpose | Bibliographic titles (a title has many physical copies). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `isbn` | varchar(17) | NULL |  |  |
| `title` | varchar(255) | NOT NULL |  |  |
| `author` | varchar(255) | NULL |  |  |
| `publisher` | varchar(150) | NULL |  |  |
| `category_id` | uuid | NULL |  |  |
| `edition` | varchar(30) | NULL |  |  |
| `publication_year` | smallint | NULL |  |  |
| `language` | varchar(20) | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_books_category` | category_id | `book_categories`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `book_copies`.book_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_books_category` | `btree (category_id)` |
| `ix_books_title` | `btree (lower((title)::text))` |
| `uq_books_isbn` | `btree (isbn) WHERE (isbn IS NOT NULL)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_books_isbn` | `CHECK (((isbn IS NULL) OR ((isbn)::text ~ '^[0-9-]{10,17}X?$'::text)))` |
| `ck_books_year` | `CHECK (((publication_year IS NULL) OR ((publication_year >= 1400) AND (publication_year <= 2100))))` |

**Triggers**: `trg_books_updated_at` → `set_updated_at()`

---

## branches

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `branches` |
| Purpose | Campuses of the school (1:N). Single-campus schools have one branch with is_main = true. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `branch_name` | varchar(150) | NOT NULL |  |  |
| `branch_code` | varchar(20) | NOT NULL |  |  |
| `address` | text | NOT NULL |  |  |
| `city` | varchar(80) | NOT NULL |  |  |
| `phone` | varchar(20) | NULL |  |  |
| `email` | varchar(255) | NULL |  |  |
| `branch_head_id` | uuid | NULL |  |  |
| `is_main` | boolean | NOT NULL | `false` |  |
| `status` | varchar(20) | NOT NULL | `'active'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |
| `deleted_at` | timestamptz | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_branches_branch_head` | branch_head_id | `employees`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `admissions`.branch_id, `announcements`.branch_id, `assets`.branch_id, `attendance_sheets`.branch_id, `book_copies`.branch_id, `calendar_events`.branch_id, `classes`.branch_id, `departments`.branch_id, `employees`.branch_id, `enrollments`.branch_id, `expenses`.branch_id, `fee_structures`.branch_id, `holidays`.branch_id, `invoices`.branch_id, `journal_lines`.branch_id, `payroll_runs`.branch_id, `purchase_orders`.branch_id, `rooms`.branch_id, `routes`.branch_id, `stores`.branch_id, `timetables`.branch_id, `transfers`.from_branch_id, `transfers`.to_branch_id, `user_branches`.branch_id, `user_permissions`.branch_id, `user_roles`.branch_id, `vehicles`.branch_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_branches_code` | `btree (branch_code)` (unique) |
| `uq_branches_one_main` | `btree (is_main) WHERE is_main` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_branches_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'inactive'::character varying, 'closed'::character varying])::text[])))` |
| `uq_branches_code` | `UNIQUE (branch_code)` |

**Triggers**: `trg_branches_updated_at` → `set_updated_at()`

---

## branding

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `branding` |
| Purpose | Look & feel of dashboard and apps. One row per school (1:1 with school). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `singleton` | boolean | NOT NULL | `true` |  |
| `school_name_display` | varchar(200) | NOT NULL |  |  |
| `logo_light` | text | NULL |  |  |
| `logo_dark` | text | NULL |  |  |
| `favicon` | text | NULL |  |  |
| `primary_color` | varchar(9) | NOT NULL | `'#1E40AF'::character varying` |  |
| `secondary_color` | varchar(9) | NULL |  |  |
| `accent_color` | varchar(9) | NULL |  |  |
| `background_color` | varchar(9) | NULL |  |  |
| `text_color` | varchar(9) | NULL |  |  |
| `font_family` | varchar(100) | NULL |  |  |
| `theme_mode` | varchar(10) | NOT NULL | `'system'::character varying` |  |
| `login_background` | text | NULL |  |  |
| `dashboard_banner` | text | NULL |  |  |
| `custom_css` | text | NULL |  | Must be sanitised by the application before rendering (XSS risk). |
| `updated_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_branding_updated_by` | updated_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `uq_branding_singleton` | `btree (singleton)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_branding_colors` | `CHECK ((((primary_color)::text ~ '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$'::text) AND ((secondary_color IS NULL) OR ((secondary_color)::text ~ '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$'::text)) AND ((accent_color IS NULL) OR ((accent_color)::text ~ '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$'::text)) AND ((background_color IS NULL) OR ((background_color)::text ~ '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$'::text)) AND ((text_color IS NULL) OR ((text_color)::text ~ '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$'::text))))` |
| `ck_branding_singleton` | `CHECK (singleton)` |
| `ck_branding_theme` | `CHECK (((theme_mode)::text = ANY ((ARRAY['light'::character varying, 'dark'::character varying, 'system'::character varying])::text[])))` |
| `uq_branding_singleton` | `UNIQUE (singleton)` |

**Triggers**: `trg_branding_updated_at` → `set_updated_at()`

---

## calendar_events

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `calendar_events` |
| Purpose | Calendar events of an academic session; branch_id NULL = all branches. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `session_id` | uuid | NOT NULL |  |  |
| `branch_id` | uuid | NULL |  |  |
| `title` | varchar(200) | NOT NULL |  |  |
| `event_type` | varchar(20) | NOT NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `created_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_calendar_events_branch` | branch_id | `branches`(id) | 0..1:N (optional one-to-many) | CASCADE |
| `fk_calendar_events_created_by` | created_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_calendar_events_session` | session_id | `sessions`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_calendar_events_dates` | `btree (session_id, start_date)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_calendar_events_dates` | `CHECK ((end_date >= start_date))` |
| `ck_calendar_events_type` | `CHECK (((event_type)::text = ANY ((ARRAY['event'::character varying, 'exam'::character varying, 'holiday'::character varying, 'meeting'::character varying, 'activity'::character varying, 'term_start'::character varying, 'term_end'::character varying, 'other'::character varying])::text[])))` |

**Triggers**: `trg_calendar_events_updated_at` → `set_updated_at()`

---

## class_subjects

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `class_subjects` |
| Purpose | Junction class <-> subject per academic session (curriculum). |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `classes` and `sessions` and `subjects` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `class_id` | uuid | NOT NULL |  |  |
| `subject_id` | uuid | NOT NULL |  |  |
| `session_id` | uuid | NOT NULL |  |  |
| `is_compulsory` | boolean | NOT NULL | `true` |  |
| `maximum_marks` | numeric(6,2) | NOT NULL | `100` |  |
| `passing_marks` | numeric(6,2) | NOT NULL | `33` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_class_subjects_class` | class_id | `classes`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_class_subjects_session` | session_id | `sessions`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_class_subjects_subject` | subject_id | `subjects`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `exam_papers`.class_subject_id, `syllabus`.class_subject_id, `teacher_subjects`.class_subject_id, `timetable_slots`.class_subject_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_class_subjects_session` | `btree (session_id, class_id)` |
| `ix_class_subjects_subject` | `btree (subject_id)` |
| `uq_class_subjects` | `btree (class_id, subject_id, session_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_class_subjects_marks` | `CHECK (((maximum_marks > (0)::numeric) AND (passing_marks >= (0)::numeric) AND (passing_marks <= maximum_marks)))` |
| `uq_class_subjects` | `UNIQUE (class_id, subject_id, session_id)` |

**Triggers**: `trg_class_subjects_updated_at` → `set_updated_at()`

---

## classes

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `classes` |
| Purpose | Grades offered by a branch (Playgroup, Nursery, Prep, Grade 1 ... Grade 12). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `name` | varchar(50) | NOT NULL |  |  |
| `grade_level` | smallint | NOT NULL |  | Ordering/promotion key: negative/zero for pre-school (e.g. -2 Playgroup, -1 Nursery, 0 Prep). |
| `description` | text | NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_classes_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `admissions`.requested_class_id, branch_id, `attendance_periods`.class_id, `attendance_sheets`.class_id, branch_id, `class_subjects`.class_id, `enrollments`.class_id, branch_id, `exam_classes`.class_id, `fee_structures`.class_id, `published_results`.class_id, `sections`.class_id, `staff_tasks`.related_class_id, `timetables`.class_id, branch_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_classes_grade` | `btree (branch_id, grade_level)` |
| `uq_classes_id_branch` | `btree (id, branch_id)` (unique) |
| `uq_classes_name` | `btree (branch_id, name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_classes_grade` | `CHECK (((grade_level >= '-3'::integer) AND (grade_level <= 16)))` |
| `uq_classes_id_branch` | `UNIQUE (id, branch_id)` |
| `uq_classes_name` | `UNIQUE (branch_id, name)` |

**Triggers**: `trg_classes_updated_at` → `set_updated_at()`

---

## consents

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `consents` |
| Purpose | Terms/privacy/photo-publication consents per user and version. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `consent_type` | varchar(50) | NOT NULL |  |  |
| `consent_version` | varchar(20) | NOT NULL |  |  |
| `accepted_at` | timestamptz | NOT NULL | `now()` |  |
| `revoked_at` | timestamptz | NULL |  |  |
| `ip_address` | inet | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_consents_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_consents` | `btree (user_id, consent_type, consent_version)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_consents_dates` | `CHECK (((revoked_at IS NULL) OR (revoked_at >= accepted_at)))` |
| `uq_consents` | `UNIQUE (user_id, consent_type, consent_version)` |

---

## conversation_members

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `conversation_members` |
| Purpose | Junction users <-> conversations (M:N). |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `conversations` and `users` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `conversation_id` | uuid | NOT NULL |  |  |
| `user_id` | uuid | NOT NULL |  |  |
| `joined_at` | timestamptz | NOT NULL | `now()` |  |
| `left_at` | timestamptz | NULL |  |  |
| `last_read_at` | timestamptz | NULL |  |  |
| `is_muted` | boolean | NOT NULL | `false` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_conversation_members_thread` | conversation_id | `conversations`(id) | 1:N (one-to-many) | CASCADE |
| `fk_conversation_members_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_conversation_members_user` | `btree (user_id)` |
| `uq_conversation_members` | `btree (conversation_id, user_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_conversation_members` | `UNIQUE (conversation_id, user_id)` |

---

## conversations

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `conversations` |
| Purpose | Conversations (parent<->teacher, staff groups ...). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `subject` | varchar(200) | NULL |  |  |
| `thread_type` | varchar(20) | NOT NULL | `'direct'::character varying` |  |
| `student_id` | uuid | NULL |  | NEW. The child a parent-teacher thread is about (for access checks and context). |
| `created_by` | uuid | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'open'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_conversations_created_by` | created_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_conversations_student` | student_id | `students`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `conversation_members`.conversation_id, `messages`.conversation_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_conversations_student` | `btree (student_id) WHERE (student_id IS NOT NULL)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_conversations_status` | `CHECK (((status)::text = ANY ((ARRAY['open'::character varying, 'closed'::character varying, 'archived'::character varying])::text[])))` |
| `ck_conversations_type` | `CHECK (((thread_type)::text = ANY ((ARRAY['direct'::character varying, 'group'::character varying, 'parent_teacher'::character varying, 'class'::character varying, 'support'::character varying])::text[])))` |

**Triggers**: `trg_conversations_updated_at` → `set_updated_at()`

---

## delegated_actions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `delegated_actions` |
| Purpose | Append-only record of work done ON BEHALF of another user ("attendance entered by School Admin for Mr. Ahmed's class"). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `staff_task_id` | uuid | NULL |  | NEW. Links the action to the delegation that authorised it. |
| `performed_by` | uuid | NOT NULL |  |  |
| `performed_for` | uuid | NULL |  |  |
| `task_type` | varchar(50) | NOT NULL |  |  |
| `module` | varchar(50) | NOT NULL |  |  |
| `entity_type` | varchar(60) | NOT NULL |  |  |
| `entity_id` | uuid | NOT NULL |  |  |
| `action` | varchar(50) | NOT NULL |  |  |
| `reason` | text | NULL |  |  |
| `metadata` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_delegated_actions_performed_by` | performed_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_delegated_actions_performed_for` | performed_for | `users`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_delegated_actions_task` | staff_task_id | `staff_tasks`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_delegated_actions_entity` | `btree (entity_type, entity_id)` |
| `ix_delegated_actions_performer` | `btree (performed_by, created_at DESC)` |
| `ix_delegated_actions_task` | `btree (staff_task_id) WHERE (staff_task_id IS NOT NULL)` |

**Triggers**: `trg_delegated_actions_append_only` → `prevent_modification()`

---

## delivery_logs

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `delivery_logs` |
| Purpose | External delivery attempts (SMS/WhatsApp/e-mail/push) with provider status. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `notification_id` | uuid | NULL |  |  |
| `user_id` | uuid | NOT NULL |  |  |
| `channel` | varchar(10) | NOT NULL |  |  |
| `provider` | varchar(50) | NOT NULL |  |  |
| `provider_reference` | varchar(150) | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'queued'::character varying` |  |
| `sent_at` | timestamptz | NULL |  |  |
| `error_message` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_delivery_logs_notification` | notification_id | `notifications`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_delivery_logs_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_delivery_logs_notification` | `btree (notification_id)` |
| `ix_delivery_logs_user` | `btree (user_id, created_at DESC)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_delivery_logs_channel` | `CHECK (((channel)::text = ANY ((ARRAY['push'::character varying, 'sms'::character varying, 'whatsapp'::character varying, 'email'::character varying])::text[])))` |
| `ck_delivery_logs_status` | `CHECK (((status)::text = ANY ((ARRAY['queued'::character varying, 'sent'::character varying, 'delivered'::character varying, 'failed'::character varying, 'bounced'::character varying])::text[])))` |

---

## departments

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `departments` |
| Purpose | Departments (Science, Admin, Accounts...). branch_id NULL = school-wide department. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `branch_id` | uuid | NULL |  |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `code` | varchar(20) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_departments_branch` | branch_id | `branches`(id) | 0..1:N (optional one-to-many) | RESTRICT |

**Referenced by:** `employees`.department_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_departments_code` | `btree (branch_id, code) NULLS NOT DISTINCT` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_departments_code` | `UNIQUE NULLS NOT DISTINCT (branch_id, code)` |

**Triggers**: `trg_departments_updated_at` → `set_updated_at()`

---

## devices

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `devices` |
| Purpose | Registered devices and push tokens per user (1:N). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `device_identifier` | varchar(255) | NOT NULL |  |  |
| `device_name` | varchar(150) | NULL |  |  |
| `device_type` | varchar(10) | NOT NULL |  |  |
| `app_type` | varchar(10) | NULL |  |  |
| `push_token` | text | NULL |  |  |
| `last_active_at` | timestamptz | NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_devices_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `login_sessions`.device_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_devices` | `btree (user_id, device_identifier)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_devices_app` | `CHECK (((app_type IS NULL) OR ((app_type)::text = ANY ((ARRAY['admin'::character varying, 'teacher'::character varying, 'parent'::character varying])::text[]))))` |
| `ck_devices_type` | `CHECK (((device_type)::text = ANY ((ARRAY['android'::character varying, 'ios'::character varying, 'web'::character varying])::text[])))` |
| `uq_devices` | `UNIQUE (user_id, device_identifier)` |

**Triggers**: `trg_devices_updated_at` → `set_updated_at()`

---

## discounts

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `discounts` |
| Purpose | Concessions (sibling, merit, staff-child ...). fee_head_id NULL = applies to all heads. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `fee_head_id` | uuid | NULL |  |  |
| `discount_type` | varchar(20) | NOT NULL |  |  |
| `discount_value` | numeric(12,2) | NOT NULL |  |  |
| `reason` | text | NOT NULL |  |  |
| `approved_by` | uuid | NOT NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_discounts_approved_by` | approved_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_discounts_category` | fee_head_id | `fee_heads`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_discounts_student` | student_id | `students`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_discounts_student` | `btree (student_id, start_date)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_discounts_dates` | `CHECK (((end_date IS NULL) OR (end_date >= start_date)))` |
| `ck_discounts_type` | `CHECK (((discount_type)::text = ANY ((ARRAY['percentage'::character varying, 'fixed'::character varying])::text[])))` |
| `ck_discounts_value` | `CHECK (((discount_value > (0)::numeric) AND (((discount_type)::text <> 'percentage'::text) OR (discount_value <= (100)::numeric))))` |

---

## drivers

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `drivers` |
| Purpose | Driver details of an employee (1:0..1). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `license_number` | varchar(30) | NOT NULL |  |  |
| `license_expiry` | date | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_drivers_employee` | employee_id | `employees`(id) | 1:1 (one-to-zero-or-one) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_drivers_license_expiry` | `btree (license_expiry)` |
| `uq_drivers_employee` | `btree (employee_id)` (unique) |
| `uq_drivers_license` | `btree (license_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_drivers_employee` | `UNIQUE (employee_id)` |
| `uq_drivers_license` | `UNIQUE (license_number)` |

**Triggers**: `trg_drivers_updated_at` → `set_updated_at()`

---

## emergency_contacts

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `emergency_contacts` |
| Purpose | Emergency contacts per employee (1:N). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `contact_name` | varchar(150) | NOT NULL |  |  |
| `relationship` | varchar(50) | NOT NULL |  |  |
| `phone` | varchar(20) | NOT NULL |  |  |
| `address` | text | NULL |  |  |
| `is_primary` | boolean | NOT NULL | `false` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_emergency_contacts_employee` | employee_id | `employees`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_emergency_contacts_employee` | `btree (employee_id)` |

---

## employee_documents

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `employee_documents` |
| Purpose | CV, degrees, CNIC copy, contracts... (1:N per employee). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `document_type` | varchar(50) | NOT NULL |  |  |
| `file_name` | varchar(255) | NULL |  |  |
| `file_path` | text | NOT NULL |  |  |
| `uploaded_by` | uuid | NULL |  |  |
| `verified_by` | uuid | NULL |  |  |
| `verified_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_employee_documents_employee` | employee_id | `employees`(id) | 1:N (one-to-many) | CASCADE |
| `fk_employee_documents_uploaded_by` | uploaded_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_employee_documents_verified_by` | verified_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_employee_documents_employee` | `btree (employee_id)` |

---

## employees

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `employees` |
| Purpose | All staff (teaching and non-teaching). user_id NULL for staff without a login (e.g. drivers, guards). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NULL |  |  |
| `employee_no` | varchar(30) | NOT NULL |  |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `department_id` | uuid | NULL |  |  |
| `designation` | varchar(100) | NOT NULL |  |  |
| `employment_type` | varchar(20) | NOT NULL |  |  |
| `joining_date` | date | NOT NULL |  |  |
| `confirmation_date` | date | NULL |  |  |
| `leaving_date` | date | NULL |  |  |
| `employment_status` | varchar(20) | NOT NULL | `'active'::character varying` |  |
| `reporting_manager_id` | uuid | NULL |  |  |
| `cnic_number` | varchar(15) | NULL |  | NEW. Sensitive. Restrict via column privileges / permission employees.cnic.view. |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |
| `deleted_at` | timestamptz | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_employees_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_employees_department` | department_id | `departments`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_employees_reporting_manager` | reporting_manager_id | `employees`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_employees_user` | user_id | `users`(id) | 0..1:0..1 | RESTRICT |

**Referenced by:** `appraisals`.employee_id, `asset_assignments`.employee_id, `book_loans`.employee_id, `branches`.branch_head_id, `drivers`.employee_id, `emergency_contacts`.employee_id, `employee_documents`.employee_id, `employees`.reporting_manager_id, `exam_schedules`.invigilator_id, `leave_balances`.employee_id, `leaves`.employee_id, `payslips`.employee_id, `salaries`.employee_id, `salary_items`.employee_id, `sections`.class_teacher_id, `staff_attendance`.employee_id, `staff_tasks`.related_teacher_id, `substitutions`.original_teacher_id, `substitutions`.substitute_teacher_id, `teacher_subjects`.teacher_id, `teachers`.employee_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_employees_branch` | `btree (branch_id, employment_status)` |
| `ix_employees_department` | `btree (department_id)` |
| `ix_employees_manager` | `btree (reporting_manager_id)` |
| `uq_employees_cnic` | `btree (cnic_number) WHERE (cnic_number IS NOT NULL)` (unique) |
| `uq_employees_no` | `btree (employee_no)` (unique) |
| `uq_employees_user` | `btree (user_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_employees_cnic` | `CHECK (((cnic_number IS NULL) OR ((cnic_number)::text ~ '^[0-9]{5}-?[0-9]{7}-?[0-9]$'::text)))` |
| `ck_employees_dates` | `CHECK ((((confirmation_date IS NULL) OR (confirmation_date >= joining_date)) AND ((leaving_date IS NULL) OR (leaving_date >= joining_date))))` |
| `ck_employees_not_self_manager` | `CHECK (((reporting_manager_id IS NULL) OR (reporting_manager_id <> id)))` |
| `ck_employees_status` | `CHECK (((employment_status)::text = ANY ((ARRAY['active'::character varying, 'on_leave'::character varying, 'suspended'::character varying, 'resigned'::character varying, 'terminated'::character varying, 'retired'::character varying])::text[])))` |
| `ck_employees_type` | `CHECK (((employment_type)::text = ANY ((ARRAY['permanent'::character varying, 'contract'::character varying, 'probation'::character varying, 'part_time'::character varying, 'visiting'::character varying, 'intern'::character varying])::text[])))` |
| `uq_employees_no` | `UNIQUE (employee_no)` |
| `uq_employees_user` | `UNIQUE (user_id)` |

**Triggers**: `trg_employees_updated_at` → `set_updated_at()`

---

## enrollments

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `enrollments` |
| Purpose | Student membership of a class/section in a session; a NEW row per session/class (history is never overwritten). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `session_id` | uuid | NOT NULL |  |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `class_id` | uuid | NOT NULL |  | Denormalised for reporting; composite FKs guarantee section->class->branch consistency. |
| `section_id` | uuid | NOT NULL |  |  |
| `roll_number` | varchar(20) | NULL |  |  |
| `admission_type` | varchar(20) | NOT NULL | `'new'::character varying` |  |
| `enrollment_date` | date | NOT NULL |  |  |
| `end_date` | date | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'active'::character varying` |  |
| `is_current` | boolean | NOT NULL | `true` |  |
| `created_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_enrollments_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_enrollments_class` | class_id, branch_id | `classes`(id, branch_id) | 1:N (one-to-many) | RESTRICT |
| `fk_enrollments_created_by` | created_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_enrollments_section` | section_id, class_id | `sections`(id, class_id) | 1:N (one-to-many) | RESTRICT |
| `fk_enrollments_session` | session_id | `sessions`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_enrollments_student` | student_id | `students`(id) | 1:N (one-to-many) — at most one child where is_current | RESTRICT |

**Referenced by:** `attendance`.enrollment_id, student_id, `exam_registrations`.enrollment_id, student_id, `invoices`.enrollment_id, student_id, `marks`.enrollment_id, student_id, `promotions`.new_enrollment_id, student_id, `promotions`.old_enrollment_id, student_id, `report_cards`.enrollment_id, student_id, `student_fees`.enrollment_id, student_id, `transfers`.from_enrollment_id, student_id, `transfers`.to_enrollment_id, student_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_enrollments_class` | `btree (session_id, class_id)` |
| `ix_enrollments_section` | `btree (section_id, session_id) WHERE is_current` |
| `uq_enrollments_current` | `btree (student_id) WHERE is_current` (unique) |
| `uq_enrollments_id_student` | `btree (id, student_id)` (unique) |
| `uq_enrollments_roll` | `btree (session_id, section_id, roll_number) WHERE ((roll_number IS NOT NULL) AND ((status)::text <> ALL ((ARRAY['transferred_out'::character varying, 'cancelled'::character varying])::text[])))` (unique) |
| `uq_enrollments_session` | `btree (student_id, session_id) WHERE ((status)::text <> ALL ((ARRAY['transferred_out'::character varying, 'cancelled'::character varying])::text[]))` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_enrollments_admission_type` | `CHECK (((admission_type)::text = ANY ((ARRAY['new'::character varying, 'promoted'::character varying, 'detained'::character varying, 'transfer_in'::character varying, 'readmission'::character varying])::text[])))` |
| `ck_enrollments_current` | `CHECK (((NOT is_current) OR ((status)::text = 'active'::text)))` |
| `ck_enrollments_dates` | `CHECK (((end_date IS NULL) OR (end_date >= enrollment_date)))` |
| `ck_enrollments_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'promoted'::character varying, 'detained'::character varying, 'completed'::character varying, 'transferred_out'::character varying, 'withdrawn'::character varying, 'cancelled'::character varying])::text[])))` |
| `uq_enrollments_id_student` | `UNIQUE (id, student_id)` |

**Triggers**: `trg_enrollments_updated_at` → `set_updated_at()`

---

## exam_classes

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `exam_classes` |
| Purpose | Classes (or specific sections) sitting an exam. section_id NULL = all sections. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `classes` and `exams` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `exam_id` | uuid | NOT NULL |  |  |
| `class_id` | uuid | NOT NULL |  |  |
| `section_id` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_exam_classes_class` | class_id | `classes`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_exam_classes_exam` | exam_id | `exams`(id) | 1:N (one-to-many) | CASCADE |
| `fk_exam_classes_section` | section_id, class_id | `sections`(id, class_id) | 0..1:N (optional one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `uq_exam_classes` | `btree (exam_id, class_id, section_id) NULLS NOT DISTINCT` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_exam_classes` | `UNIQUE NULLS NOT DISTINCT (exam_id, class_id, section_id)` |

---

## exam_papers

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `exam_papers` |
| Purpose | Papers of an exam with mark distribution (theory + practical = total). |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `class_subjects` and `exams` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `exam_id` | uuid | NOT NULL |  |  |
| `class_subject_id` | uuid | NOT NULL |  |  |
| `total_marks` | numeric(6,2) | NOT NULL |  |  |
| `passing_marks` | numeric(6,2) | NOT NULL |  |  |
| `theory_marks` | numeric(6,2) | NOT NULL |  |  |
| `practical_marks` | numeric(6,2) | NOT NULL | `0` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_exam_papers_class_subject` | class_subject_id | `class_subjects`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_exam_papers_exam` | exam_id | `exams`(id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `exam_schedules`.exam_paper_id, `marks`.exam_paper_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_exam_papers_class_subject` | `btree (class_subject_id)` |
| `uq_exam_papers` | `btree (exam_id, class_subject_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_exam_papers_marks` | `CHECK (((total_marks > (0)::numeric) AND (passing_marks >= (0)::numeric) AND (passing_marks <= total_marks) AND (theory_marks >= (0)::numeric) AND (practical_marks >= (0)::numeric) AND ((theory_marks + practical_marks) = total_marks)))` |
| `uq_exam_papers` | `UNIQUE (exam_id, class_subject_id)` |

**Triggers**: `trg_exam_papers_updated_at` → `set_updated_at()`

---

## exam_registrations

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `exam_registrations` |
| Purpose | Students registered for an exam. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `exam_id` | uuid | NOT NULL |  |  |
| `student_id` | uuid | NOT NULL |  |  |
| `enrollment_id` | uuid | NOT NULL |  |  |
| `roll_number` | varchar(20) | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'registered'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_exam_registrations_enrollment` | enrollment_id, student_id | `enrollments`(id, student_id) | 1:N (one-to-many) | RESTRICT |
| `fk_exam_registrations_exam` | exam_id | `exams`(id) | 1:N (one-to-many) | CASCADE |
| `fk_exam_registrations_student` | student_id | `students`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_exam_registrations_student` | `btree (student_id)` |
| `uq_exam_registrations` | `btree (exam_id, enrollment_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_exam_registrations_status` | `CHECK (((status)::text = ANY ((ARRAY['registered'::character varying, 'withheld'::character varying, 'exempted'::character varying, 'absent'::character varying, 'cancelled'::character varying])::text[])))` |
| `uq_exam_registrations` | `UNIQUE (exam_id, enrollment_id)` |

---

## exam_schedules

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `exam_schedules` |
| Purpose | Date/time/room sittings of an exam paper (1:N to allow per-section or multi-session sittings). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `exam_paper_id` | uuid | NOT NULL |  |  |
| `section_id` | uuid | NULL |  |  |
| `exam_date` | date | NOT NULL |  |  |
| `start_time` | time | NOT NULL |  |  |
| `end_time` | time | NOT NULL |  |  |
| `room_id` | uuid | NULL |  |  |
| `invigilator_id` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_exam_schedules_exam_subject` | exam_paper_id | `exam_papers`(id) | 1:N (one-to-many) | CASCADE |
| `fk_exam_schedules_invigilator` | invigilator_id | `employees`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_exam_schedules_room` | room_id | `rooms`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_exam_schedules_section` | section_id | `sections`(id) | 0..1:N (optional one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_exam_schedules_date` | `btree (exam_date, room_id)` |
| `ix_exam_schedules_exam_subject` | `btree (exam_paper_id)` |
| `ix_exam_schedules_invigilator` | `btree (invigilator_id, exam_date)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_exam_schedules_time` | `CHECK ((end_time > start_time))` |

---

## exams

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `exams` |
| Purpose | Examination events in a session/term. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `session_id` | uuid | NOT NULL |  |  |
| `term_id` | uuid | NULL |  |  |
| `grading_scale_id` | uuid | NULL |  | NEW. Scale used to grade this exam (NULL = school default scale). |
| `name` | varchar(150) | NOT NULL |  |  |
| `exam_type` | varchar(20) | NOT NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `created_by` | uuid | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_exams_created_by` | created_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_exams_grading_scale` | grading_scale_id | `grading_scales`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_exams_session` | session_id | `sessions`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_exams_term` | term_id | `terms`(id) | 0..1:N (optional one-to-many) | RESTRICT |

**Referenced by:** `exam_classes`.exam_id, `exam_papers`.exam_id, `exam_registrations`.exam_id, `published_results`.exam_id, `report_cards`.exam_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_exams_name` | `btree (session_id, name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_exams_dates` | `CHECK ((end_date >= start_date))` |
| `ck_exams_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'scheduled'::character varying, 'ongoing'::character varying, 'marks_entry'::character varying, 'completed'::character varying, 'published'::character varying, 'cancelled'::character varying])::text[])))` |
| `ck_exams_type` | `CHECK (((exam_type)::text = ANY ((ARRAY['monthly_test'::character varying, 'term'::character varying, 'mid_term'::character varying, 'final'::character varying, 'pre_board'::character varying, 'unit_test'::character varying, 'quiz'::character varying, 'practical'::character varying, 'other'::character varying])::text[])))` |
| `uq_exams_name` | `UNIQUE (session_id, name)` |

**Triggers**: `trg_exams_updated_at` → `set_updated_at()`

---

## expense_categories

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `expense_categories` |
| Purpose | Expense heads mapped to expense accounts. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `account_id` | uuid | NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_expense_categories_account` | account_id | `accounts`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `expenses`.category_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_expense_categories_name` | `btree (name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_expense_categories_name` | `UNIQUE (name)` |

---

## expenses

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `expenses` |
| Purpose | School expenditures with approval workflow. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `expense_number` | varchar(30) | NOT NULL |  |  |
| `category_id` | uuid | NOT NULL |  |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL |  |  |
| `expense_date` | date | NOT NULL |  |  |
| `payment_method` | varchar(20) | NOT NULL |  |  |
| `description` | text | NOT NULL |  |  |
| `attachment_path` | text | NULL |  |  |
| `recorded_by` | uuid | NOT NULL |  |  |
| `approved_by` | uuid | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_expenses_approved_by` | approved_by | `users`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_expenses_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_expenses_category` | category_id | `expense_categories`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_expenses_recorded_by` | recorded_by | `users`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `vehicle_maintenance`.expense_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_expenses_branch_date` | `btree (branch_id, expense_date)` |
| `ix_expenses_category` | `btree (category_id)` |
| `uq_expenses_number` | `btree (expense_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_expenses_amount` | `CHECK ((amount > (0)::numeric))` |
| `ck_expenses_approval` | `CHECK ((((status)::text <> ALL ((ARRAY['approved'::character varying, 'paid'::character varying])::text[])) OR (approved_by IS NOT NULL)))` |
| `ck_expenses_method` | `CHECK (((payment_method)::text = ANY ((ARRAY['cash'::character varying, 'bank_transfer'::character varying, 'cheque'::character varying, 'card'::character varying, 'online'::character varying])::text[])))` |
| `ck_expenses_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'approved'::character varying, 'rejected'::character varying, 'paid'::character varying, 'cancelled'::character varying])::text[])))` |
| `uq_expenses_number` | `UNIQUE (expense_number)` |

**Triggers**: `trg_expenses_updated_at` → `set_updated_at()`

---

## exports

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `exports` |
| Purpose | Async report/data exports (requires reports.export). Files expire. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `requested_by` | uuid | NOT NULL |  |  |
| `export_type` | varchar(50) | NOT NULL |  |  |
| `filters` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `file_path` | text | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'queued'::character varying` |  |
| `error_message` | text | NULL |  |  |
| `completed_at` | timestamptz | NULL |  |  |
| `expires_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_exports_requested_by` | requested_by | `users`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_exports_user` | `btree (requested_by, created_at DESC)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_exports_status` | `CHECK (((status)::text = ANY ((ARRAY['queued'::character varying, 'running'::character varying, 'completed'::character varying, 'failed'::character varying, 'expired'::character varying])::text[])))` |

---

## fee_heads

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `fee_heads` |
| Purpose | Fee heads: Tuition, Admission, Examination, Transport, Laboratory ... |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `category_type` | varchar(20) | NOT NULL |  |  |
| `is_recurring` | boolean | NOT NULL | `true` |  |
| `account_id` | uuid | NULL |  | NEW. Income account credited when this fee is invoiced (FK added after accounts). |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_fee_heads_account` | account_id | `accounts`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `discounts`.fee_head_id, `fee_items`.fee_head_id, `invoice_items`.fee_head_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_fee_heads_name` | `btree (name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_fee_heads_type` | `CHECK (((category_type)::text = ANY ((ARRAY['tuition'::character varying, 'admission'::character varying, 'examination'::character varying, 'transport'::character varying, 'laboratory'::character varying, 'library'::character varying, 'sports'::character varying, 'fine'::character varying, 'security_deposit'::character varying, 'other'::character varying])::text[])))` |
| `uq_fee_heads_name` | `UNIQUE (name)` |

**Triggers**: `trg_fee_heads_updated_at` → `set_updated_at()`

---

## fee_items

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `fee_items` |
| Purpose | Amount per fee head inside a fee structure. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `fee_heads` and `fee_structures` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `fee_structure_id` | uuid | NOT NULL |  |  |
| `fee_head_id` | uuid | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL |  |  |
| `is_mandatory` | boolean | NOT NULL | `true` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_fee_items_category` | fee_head_id | `fee_heads`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_fee_items_structure` | fee_structure_id | `fee_structures`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_fee_items_category` | `btree (fee_head_id)` |
| `uq_fee_items` | `btree (fee_structure_id, fee_head_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_fee_items_amount` | `CHECK ((amount >= (0)::numeric))` |
| `uq_fee_items` | `UNIQUE (fee_structure_id, fee_head_id)` |

---

## fee_structures

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `fee_structures` |
| Purpose | Fee plan for a session, optionally per class/branch (NULL = applies to all). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(150) | NOT NULL |  |  |
| `session_id` | uuid | NOT NULL |  |  |
| `class_id` | uuid | NULL |  |  |
| `branch_id` | uuid | NULL |  |  |
| `frequency` | varchar(20) | NOT NULL |  |  |
| `effective_from` | date | NOT NULL |  |  |
| `effective_to` | date | NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_fee_structures_branch` | branch_id | `branches`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_fee_structures_class` | class_id | `classes`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_fee_structures_session` | session_id | `sessions`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `fee_items`.fee_structure_id, `student_fees`.fee_structure_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_fee_structures_lookup` | `btree (session_id, class_id, branch_id)` |
| `uq_fee_structures_name` | `btree (session_id, name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_fee_structures_dates` | `CHECK (((effective_to IS NULL) OR (effective_to >= effective_from)))` |
| `ck_fee_structures_frequency` | `CHECK (((frequency)::text = ANY ((ARRAY['one_time'::character varying, 'monthly'::character varying, 'bi_monthly'::character varying, 'quarterly'::character varying, 'half_yearly'::character varying, 'yearly'::character varying])::text[])))` |
| `uq_fee_structures_name` | `UNIQUE (session_id, name)` |

**Triggers**: `trg_fee_structures_updated_at` → `set_updated_at()`

---

## files

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `files` |
| Purpose | Metadata of every uploaded file (object storage). Polymorphic link via entity_type/entity_id. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `uploaded_by` | uuid | NULL |  |  |
| `entity_type` | varchar(60) | NOT NULL |  |  |
| `entity_id` | uuid | NULL |  |  |
| `original_name` | varchar(255) | NOT NULL |  |  |
| `storage_path` | text | NOT NULL |  | Object key in the tenant's private bucket/prefix; served through signed URLs only. |
| `mime_type` | varchar(100) | NOT NULL |  |  |
| `file_size` | bigint | NOT NULL |  |  |
| `checksum` | varchar(128) | NULL |  |  |
| `visibility` | varchar(20) | NOT NULL | `'private'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `deleted_at` | timestamptz | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_files_uploaded_by` | uploaded_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `school`.logo_file_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_files_entity` | `btree (entity_type, entity_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_files_size` | `CHECK ((file_size >= 0))` |
| `ck_files_visibility` | `CHECK (((visibility)::text = ANY ((ARRAY['private'::character varying, 'internal'::character varying, 'parents'::character varying, 'public'::character varying])::text[])))` |

---

## gps_logs

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `gps_logs` |
| Purpose | GPS pings - very high volume. Candidate for monthly range partitioning on recorded_at and short retention. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `vehicle_id` | uuid | NOT NULL |  |  |
| `latitude` | numeric(9,6) | NOT NULL |  |  |
| `longitude` | numeric(9,6) | NOT NULL |  |  |
| `speed_kmh` | numeric(5,1) | NULL |  |  |
| `recorded_at` | timestamptz | NOT NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_gps_logs_vehicle` | vehicle_id | `vehicles`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_gps_logs_vehicle` | `btree (vehicle_id, recorded_at DESC)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_gps_logs_coords` | `CHECK ((((latitude >= ('-90'::integer)::numeric) AND (latitude <= (90)::numeric)) AND ((longitude >= ('-180'::integer)::numeric) AND (longitude <= (180)::numeric))))` |

---

## grade_bands

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `grade_bands` |
| Purpose | Bands of a grading scale (e.g. 80-100 = A+). Non-overlap enforced by trigger. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `grading_scale_id` | uuid | NOT NULL |  |  |
| `minimum_percentage` | numeric(5,2) | NOT NULL |  |  |
| `maximum_percentage` | numeric(5,2) | NOT NULL |  |  |
| `grade` | varchar(5) | NOT NULL |  |  |
| `grade_point` | numeric(3,2) | NULL |  |  |
| `remarks` | varchar(100) | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_grade_bands_scale` | grading_scale_id | `grading_scales`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_grade_bands_grade` | `btree (grading_scale_id, grade)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_grade_bands_range` | `CHECK (((minimum_percentage >= (0)::numeric) AND (maximum_percentage <= (100)::numeric) AND (minimum_percentage <= maximum_percentage)))` |
| `uq_grade_bands_grade` | `UNIQUE (grading_scale_id, grade)` |

**Triggers**: `trg_grade_bands_overlap` → `check_grading_band_overlap()`

---

## grades

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `grades` |
| Purpose | Grade of a submission (1:0..1). marks_obtained <= assignments.total_marks enforced by trigger. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `submission_id` | uuid | NOT NULL |  |  |
| `marks_obtained` | numeric(6,2) | NOT NULL |  |  |
| `feedback` | text | NULL |  |  |
| `graded_by` | uuid | NOT NULL |  |  |
| `graded_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_grades_graded_by` | graded_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_grades_submission` | submission_id | `submissions`(id) | 1:1 (one-to-zero-or-one) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_grades_submission` | `btree (submission_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_grades_marks` | `CHECK ((marks_obtained >= (0)::numeric))` |
| `uq_grades_submission` | `UNIQUE (submission_id)` |

**Triggers**: `trg_grades_check` → `check_assignment_grade()`

---

## grading_scales

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `grading_scales` |
| Purpose | Grading systems (percentage bands, GPA, board-specific). Supports differing Pakistani assessment schemes. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `session_id` | uuid | NULL |  |  |
| `is_default` | boolean | NOT NULL | `false` |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_grading_scales_session` | session_id | `sessions`(id) | 0..1:N (optional one-to-many) | RESTRICT |

**Referenced by:** `exams`.grading_scale_id, `grade_bands`.grading_scale_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_grading_scales_default` | `btree (is_default) WHERE is_default` (unique) |
| `uq_grading_scales_name` | `btree (name, session_id) NULLS NOT DISTINCT` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_grading_scales_name` | `UNIQUE NULLS NOT DISTINCT (name, session_id)` |

**Triggers**: `trg_grading_scales_updated_at` → `set_updated_at()`

---

## guardians

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `guardians` |
| Purpose | Junction students <-> parents (M:N) with per-link access rights. Parent-app authorisation MUST check this table. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `parents` and `students` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `parent_id` | uuid | NOT NULL |  |  |
| `relationship` | varchar(20) | NOT NULL |  |  |
| `is_primary` | boolean | NOT NULL | `false` |  |
| `is_emergency_contact` | boolean | NOT NULL | `false` |  |
| `can_view_results` | boolean | NOT NULL | `true` |  |
| `can_view_fees` | boolean | NOT NULL | `true` |  |
| `can_pay_fees` | boolean | NOT NULL | `true` |  |
| `can_receive_notifications` | boolean | NOT NULL | `true` |  |
| `access_status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `approved_by` | uuid | NULL |  |  |
| `approved_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_guardians_approved_by` | approved_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_guardians_parent` | parent_id | `parents`(id) | 1:N (one-to-many) | CASCADE |
| `fk_guardians_student` | student_id | `students`(id) | 1:N (one-to-many) — at most one child where is_primary | CASCADE |

**Referenced by:** `leave_requests`.student_id, parent_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_guardians_parent` | `btree (parent_id)` |
| `uq_guardians` | `btree (student_id, parent_id)` (unique) |
| `uq_guardians_one_primary` | `btree (student_id) WHERE is_primary` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_guardians_access` | `CHECK (((access_status)::text = ANY ((ARRAY['pending'::character varying, 'approved'::character varying, 'revoked'::character varying, 'blocked'::character varying])::text[])))` |
| `ck_guardians_pay_requires_view` | `CHECK (((NOT can_pay_fees) OR can_view_fees))` |
| `ck_guardians_relationship` | `CHECK (((relationship)::text = ANY ((ARRAY['father'::character varying, 'mother'::character varying, 'guardian'::character varying, 'grandfather'::character varying, 'grandmother'::character varying, 'brother'::character varying, 'sister'::character varying, 'uncle'::character varying, 'aunt'::character varying, 'other'::character varying])::text[])))` |
| `uq_guardians` | `UNIQUE (student_id, parent_id)` |

**Triggers**: `trg_guardians_updated_at` → `set_updated_at()`

---

## holidays

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `holidays` |
| Purpose | Holidays (attendance is not expected). branch_id NULL = whole school. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `branch_id` | uuid | NULL |  |  |
| `name` | varchar(150) | NOT NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_holidays_branch` | branch_id | `branches`(id) | 0..1:N (optional one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_holidays_dates` | `btree (start_date, end_date)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_holidays_dates` | `CHECK ((end_date >= start_date))` |

---

## homework

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `homework` |
| Purpose | Homework posted by a teacher for their class-subject-section. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `teacher_subject_id` | uuid | NOT NULL |  |  |
| `title` | varchar(200) | NOT NULL |  |  |
| `description` | text | NOT NULL |  |  |
| `assigned_date` | date | NOT NULL | `CURRENT_DATE` |  |
| `due_date` | date | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `created_by` | uuid | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_homework_assignment` | teacher_subject_id | `teacher_subjects`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_homework_created_by` | created_by | `users`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `assignments`.homework_id, `homework_files`.homework_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_homework_assignment` | `btree (teacher_subject_id, assigned_date DESC)` |
| `ix_homework_due` | `btree (due_date) WHERE ((status)::text = 'published'::text)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_homework_dates` | `CHECK ((due_date >= assigned_date))` |
| `ck_homework_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'published'::character varying, 'closed'::character varying, 'cancelled'::character varying])::text[])))` |

**Triggers**: `trg_homework_updated_at` → `set_updated_at()`

---

## homework_files

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `homework_files` |
| Purpose | Files attached to homework (1:N). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `homework_id` | uuid | NOT NULL |  |  |
| `file_name` | varchar(255) | NOT NULL |  |  |
| `file_path` | text | NOT NULL |  |  |
| `uploaded_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_homework_files_homework` | homework_id | `homework`(id) | 1:N (one-to-many) | CASCADE |
| `fk_homework_files_uploaded_by` | uploaded_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_homework_files_homework` | `btree (homework_id)` |

---

## integrations

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `integrations` |
| Purpose | School-level integrations (own SMS gateway, JazzCash merchant, Firebase project ...). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `provider` | varchar(50) | NOT NULL |  |  |
| `integration_type` | varchar(20) | NOT NULL |  |  |
| `credentials_secret_ref` | varchar(255) | NULL |  | Secrets-manager reference (was credentials_secret_key). No API keys in the DB. |
| `configuration` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `status` | varchar(20) | NOT NULL | `'inactive'::character varying` |  |
| `configured_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_integrations_configured_by` | configured_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `uq_integrations` | `btree (provider, integration_type)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_integrations_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'inactive'::character varying, 'error'::character varying])::text[])))` |
| `ck_integrations_type` | `CHECK (((integration_type)::text = ANY ((ARRAY['sms'::character varying, 'whatsapp'::character varying, 'email'::character varying, 'push'::character varying, 'payment_gateway'::character varying, 'biometric'::character varying, 'other'::character varying])::text[])))` |
| `uq_integrations` | `UNIQUE (provider, integration_type)` |

**Triggers**: `trg_integrations_updated_at` → `set_updated_at()`

---

## invoice_adjustments

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `invoice_adjustments` |
| Purpose | Auditable changes to an issued invoice (instead of silently editing it). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `invoice_id` | uuid | NOT NULL |  |  |
| `adjustment_type` | varchar(20) | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL |  |  |
| `reason` | text | NOT NULL |  |  |
| `approved_by` | uuid | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_invoice_adjustments_approved_by` | approved_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_invoice_adjustments_invoice` | invoice_id | `invoices`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_invoice_adjustments_invoice` | `btree (invoice_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_invoice_adjustments_amount` | `CHECK ((amount > (0)::numeric))` |
| `ck_invoice_adjustments_type` | `CHECK (((adjustment_type)::text = ANY ((ARRAY['discount'::character varying, 'waiver'::character varying, 'fine'::character varying, 'late_fee'::character varying, 'correction_increase'::character varying, 'correction_decrease'::character varying])::text[])))` |

---

## invoice_items

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `invoice_items` |
| Purpose | Lines of an invoice (snapshot of fee amounts at billing). invoice.subtotal is recalculated from these by trigger. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `invoice_id` | uuid | NOT NULL |  |  |
| `fee_head_id` | uuid | NOT NULL |  |  |
| `description` | varchar(255) | NOT NULL |  |  |
| `quantity` | numeric(8,2) | NOT NULL | `1` |  |
| `unit_amount` | numeric(12,2) | NOT NULL |  |  |
| `total_amount` | numeric(12,2) | NULL | GENERATED: `round((quantity * unit_amount), 2)` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_invoice_items_category` | fee_head_id | `fee_heads`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_invoice_items_invoice` | invoice_id | `invoices`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_invoice_items_category` | `btree (fee_head_id)` |
| `ix_invoice_items_invoice` | `btree (invoice_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_invoice_items_values` | `CHECK (((quantity > (0)::numeric) AND (unit_amount >= (0)::numeric)))` |

**Triggers**: `trg_invoice_items_subtotal` → `recalc_invoice_subtotal()`

---

## invoices

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `invoices` |
| Purpose | Student fee invoices; amounts are a snapshot at billing time. paid_amount is maintained from payment_allocations by trigger. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `invoice_number` | varchar(40) | NOT NULL |  |  |
| `student_id` | uuid | NOT NULL |  |  |
| `enrollment_id` | uuid | NOT NULL |  |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `billing_period` | varchar(20) | NOT NULL |  | e.g. 2026-09 for monthly, 2026-Q3, 2026-27 for yearly. |
| `issue_date` | date | NOT NULL | `CURRENT_DATE` |  |
| `due_date` | date | NOT NULL |  |  |
| `subtotal` | numeric(12,2) | NOT NULL | `0` |  |
| `discount_amount` | numeric(12,2) | NOT NULL | `0` |  |
| `fine_amount` | numeric(12,2) | NOT NULL | `0` |  |
| `total_amount` | numeric(12,2) | NULL | GENERATED: `((subtotal - discount_amount) + fine_amount)` |  |
| `paid_amount` | numeric(12,2) | NOT NULL | `0` |  |
| `balance_amount` | numeric(12,2) | NULL | GENERATED: `(((subtotal - discount_amount) + fine_amount) - paid_amount)` |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `generated_by` | uuid | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_invoices_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_invoices_enrollment` | enrollment_id, student_id | `enrollments`(id, student_id) | 1:N (one-to-many) | RESTRICT |
| `fk_invoices_generated_by` | generated_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_invoices_student` | student_id | `students`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `invoice_adjustments`.invoice_id, `invoice_items`.invoice_id, `online_payments`.invoice_id, `payment_allocations`.invoice_id, `payment_reminders`.invoice_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_invoices_outstanding` | `btree (branch_id, due_date) WHERE ((status)::text = ANY ((ARRAY['issued'::character varying, 'partially_paid'::character varying, 'overdue'::character varying])::text[]))` |
| `ix_invoices_period` | `btree (billing_period, branch_id)` |
| `ix_invoices_student` | `btree (student_id, issue_date DESC)` |
| `uq_invoices_number` | `btree (invoice_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_invoices_amounts` | `CHECK (((subtotal >= (0)::numeric) AND (discount_amount >= (0)::numeric) AND (fine_amount >= (0)::numeric) AND (discount_amount <= subtotal) AND (paid_amount >= (0)::numeric) AND (paid_amount <= ((subtotal - discount_amount) + fine_amount))))` |
| `ck_invoices_dates` | `CHECK ((due_date >= issue_date))` |
| `ck_invoices_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'issued'::character varying, 'partially_paid'::character varying, 'paid'::character varying, 'overdue'::character varying, 'cancelled'::character varying, 'void'::character varying])::text[])))` |
| `uq_invoices_number` | `UNIQUE (invoice_number)` |

**Triggers**: `trg_invoices_updated_at` → `set_updated_at()`

---

## item_categories

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `item_categories` |
| Purpose | Categories for consumables and fixed assets. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `assets`.category_id, `items`.category_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_item_categories_name` | `btree (name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_item_categories_name` | `UNIQUE (name)` |

---

## items

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `items` |
| Purpose | Stock-keeping items (stationery, uniforms, lab supplies ...). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `category_id` | uuid | NOT NULL |  |  |
| `name` | varchar(150) | NOT NULL |  |  |
| `item_code` | varchar(30) | NOT NULL |  |  |
| `unit` | varchar(20) | NOT NULL |  |  |
| `minimum_stock` | numeric(12,2) | NOT NULL | `0` |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_items_category` | category_id | `item_categories`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `purchase_order_items`.item_id, `stock_movements`.item_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_items_category` | `btree (category_id)` |
| `uq_items_code` | `btree (item_code)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_items_min` | `CHECK ((minimum_stock >= (0)::numeric))` |
| `uq_items_code` | `UNIQUE (item_code)` |

**Triggers**: `trg_items_updated_at` → `set_updated_at()`

---

## journal_entries

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `journal_entries` |
| Purpose | Journal headers. A posted entry must balance (debit = credit) and becomes immutable (triggers). Corrections = reversal entries. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `entry_number` | varchar(30) | NOT NULL |  |  |
| `accounting_period_id` | uuid | NOT NULL |  |  |
| `entry_date` | date | NOT NULL |  |  |
| `description` | text | NOT NULL |  |  |
| `source_type` | varchar(40) | NULL |  | Polymorphic origin: fee_payment, fee_invoice, expense, payroll_run, fee_refund ... |
| `source_id` | uuid | NULL |  |  |
| `reversal_of_id` | uuid | NULL |  |  |
| `created_by` | uuid | NOT NULL |  |  |
| `posted_by` | uuid | NULL |  |  |
| `posted_at` | timestamptz | NULL |  |  |
| `status` | varchar(10) | NOT NULL | `'draft'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_journal_entries_created_by` | created_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_journal_entries_period` | accounting_period_id | `accounting_periods`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_journal_entries_posted_by` | posted_by | `users`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_journal_entries_reversal` | reversal_of_id | `journal_entries`(id) | 0..1:N (optional one-to-many) | RESTRICT |

**Referenced by:** `journal_entries`.reversal_of_id, `journal_lines`.journal_entry_id, `transactions`.journal_entry_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_journal_entries_period` | `btree (accounting_period_id, entry_date)` |
| `ix_journal_entries_source` | `btree (source_type, source_id)` |
| `uq_journal_entries_number` | `btree (entry_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_journal_entries_posted` | `CHECK ((((status)::text = 'draft'::text) OR ((status)::text = 'void'::text) OR (posted_at IS NOT NULL)))` |
| `ck_journal_entries_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'posted'::character varying, 'reversed'::character varying, 'void'::character varying])::text[])))` |
| `uq_journal_entries_number` | `UNIQUE (entry_number)` |

**Triggers**: `trg_journal_entries_check` → `check_journal_entry()`, `trg_journal_entries_updated_at` → `set_updated_at()`

---

## journal_lines

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `journal_lines` |
| Purpose | Debit/credit lines: exactly one side non-zero per line. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `journal_entry_id` | uuid | NOT NULL |  |  |
| `account_id` | uuid | NOT NULL |  |  |
| `debit` | numeric(14,2) | NOT NULL | `0` |  |
| `credit` | numeric(14,2) | NOT NULL | `0` |  |
| `branch_id` | uuid | NULL |  | NEW. Cost-centre for branch-wise P&L. |
| `description` | text | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_journal_lines_account` | account_id | `accounts`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_journal_lines_branch` | branch_id | `branches`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_journal_lines_entry` | journal_entry_id | `journal_entries`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_journal_lines_account` | `btree (account_id)` |
| `ix_journal_lines_entry` | `btree (journal_entry_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_journal_lines_amounts` | `CHECK (((debit >= (0)::numeric) AND (credit >= (0)::numeric) AND ((debit = (0)::numeric) <> (credit = (0)::numeric))))` |

**Triggers**: `trg_journal_lines_protect` → `protect_journal_lines()`

---

## leave_balances

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `leave_balances` |
| Purpose | Leave entitlement and usage per employee/type/year. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `employees` and `leave_types` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `leave_type_id` | uuid | NOT NULL |  |  |
| `academic_or_calendar_year` | smallint | NOT NULL |  |  |
| `allocated_days` | numeric(5,1) | NOT NULL | `0` |  |
| `used_days` | numeric(5,1) | NOT NULL | `0` |  |
| `remaining_days` | numeric(5,1) | NULL | GENERATED: `(allocated_days - used_days)` | Generated: allocated_days - used_days (may go negative for unpaid excess). |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_leave_balances_employee` | employee_id | `employees`(id) | 1:N (one-to-many) | CASCADE |
| `fk_leave_balances_type` | leave_type_id | `leave_types`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `uq_leave_balances` | `btree (employee_id, leave_type_id, academic_or_calendar_year)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_leave_balances_days` | `CHECK (((allocated_days >= (0)::numeric) AND (used_days >= (0)::numeric)))` |
| `uq_leave_balances` | `UNIQUE (employee_id, leave_type_id, academic_or_calendar_year)` |

**Triggers**: `trg_leave_balances_updated_at` → `set_updated_at()`

---

## leave_requests

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `leave_requests` |
| Purpose | Student leave requested by a parent. Composite FK to guardians guarantees the parent is a guardian of that student. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `parent_id` | uuid | NOT NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NOT NULL |  |  |
| `reason` | text | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `reviewed_by` | uuid | NULL |  |  |
| `reviewed_at` | timestamptz | NULL |  |  |
| `review_remarks` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_leave_requests_guardian` | student_id, parent_id | `guardians`(student_id, parent_id) | 1:N (one-to-many) | CASCADE |
| `fk_leave_requests_parent` | parent_id | `parents`(id) | 1:N (one-to-many) | CASCADE |
| `fk_leave_requests_reviewed_by` | reviewed_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_leave_requests_student` | student_id | `students`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_leave_requests_parent` | `btree (parent_id, start_date DESC)` |
| `ix_leave_requests_pending` | `btree (status) WHERE ((status)::text = 'pending'::text)` |
| `ix_leave_requests_student` | `btree (student_id, start_date)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_leave_requests_dates` | `CHECK ((end_date >= start_date))` |
| `ck_leave_requests_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'approved'::character varying, 'rejected'::character varying, 'cancelled'::character varying])::text[])))` |

**Triggers**: `trg_leave_requests_updated_at` → `set_updated_at()`

---

## leave_types

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `leave_types` |
| Purpose | Leave categories (Casual, Sick, Maternity ...) with yearly allowance in days. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(60) | NOT NULL |  |  |
| `annual_allowance` | numeric(5,1) | NOT NULL | `0` |  |
| `is_paid` | boolean | NOT NULL | `true` |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `leave_balances`.leave_type_id, `leaves`.leave_type_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_leave_types_name` | `btree (name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_leave_types_allowance` | `CHECK ((annual_allowance >= (0)::numeric))` |
| `uq_leave_types_name` | `UNIQUE (name)` |

**Triggers**: `trg_leave_types_updated_at` → `set_updated_at()`

---

## leaves

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `leaves` |
| Purpose | Leave applications of staff (1:N per employee). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `leave_type_id` | uuid | NOT NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NOT NULL |  |  |
| `total_days` | numeric(5,1) | NOT NULL |  |  |
| `reason` | text | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `approved_by` | uuid | NULL |  |  |
| `decided_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_leaves_approved_by` | approved_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_leaves_employee` | employee_id | `employees`(id) | 1:N (one-to-many) | CASCADE |
| `fk_leaves_type` | leave_type_id | `leave_types`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_leaves_employee` | `btree (employee_id, start_date)` |
| `ix_leaves_pending` | `btree (status) WHERE ((status)::text = 'pending'::text)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_leaves_dates` | `CHECK ((end_date >= start_date))` |
| `ck_leaves_days` | `CHECK ((total_days > (0)::numeric))` |
| `ck_leaves_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'approved'::character varying, 'rejected'::character varying, 'cancelled'::character varying])::text[])))` |

**Triggers**: `trg_leaves_updated_at` → `set_updated_at()`

---

## lesson_plans

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `lesson_plans` |
| Purpose | Lesson plans written against a teaching assignment. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `teacher_subject_id` | uuid | NOT NULL |  |  |
| `topic_id` | uuid | NULL |  |  |
| `lesson_title` | varchar(200) | NOT NULL |  |  |
| `lesson_date` | date | NOT NULL |  |  |
| `objectives` | text | NULL |  |  |
| `activities` | text | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `created_by` | uuid | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_lesson_plans_assignment` | teacher_subject_id | `teacher_subjects`(id) | 1:N (one-to-many) | CASCADE |
| `fk_lesson_plans_created_by` | created_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_lesson_plans_topic` | topic_id | `topics`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_lesson_plans_assignment` | `btree (teacher_subject_id, lesson_date)` |
| `ix_lesson_plans_topic` | `btree (topic_id) WHERE (topic_id IS NOT NULL)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_lesson_plans_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'submitted'::character varying, 'approved'::character varying, 'delivered'::character varying, 'cancelled'::character varying])::text[])))` |

**Triggers**: `trg_lesson_plans_updated_at` → `set_updated_at()`

---

## login_sessions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `login_sessions` |
| Purpose | Login sessions / refresh tokens (hash only). revoked_at enables forced logout. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `session_token_hash` | varchar(128) | NOT NULL |  |  |
| `device_id` | uuid | NULL |  |  |
| `ip_address` | inet | NULL |  |  |
| `user_agent` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `last_seen_at` | timestamptz | NULL |  |  |
| `expires_at` | timestamptz | NOT NULL |  |  |
| `revoked_at` | timestamptz | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_login_sessions_device` | device_id | `devices`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_login_sessions_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_login_sessions_device` | `btree (device_id) WHERE (device_id IS NOT NULL)` |
| `ix_login_sessions_user` | `btree (user_id, expires_at)` |
| `uq_login_sessions_token` | `btree (session_token_hash)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_login_sessions_expiry` | `CHECK ((expires_at > created_at))` |
| `uq_login_sessions_token` | `UNIQUE (session_token_hash)` |

---

## marks

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `marks` |
| Purpose | Marks per student per exam paper. Upper bounds vs exam_papers checked by trigger. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `exam_paper_id` | uuid | NOT NULL |  |  |
| `student_id` | uuid | NOT NULL |  |  |
| `enrollment_id` | uuid | NOT NULL |  |  |
| `attendance_status` | varchar(10) | NOT NULL | `'present'::character varying` | NEW. Distinguishes absent (no marks) from zero marks. |
| `theory_obtained` | numeric(6,2) | NULL |  |  |
| `practical_obtained` | numeric(6,2) | NULL |  |  |
| `obtained_marks` | numeric(6,2) | NULL | GENERATED: ` CASE     WHEN ((theory_obtained IS NULL) AND (practical_obtained IS NULL)) THEN NULL     ELSE (COALESCE(theory_obtained, (0)) + COALESCE(practical_obtained, (0))) END` | Generated: theory_obtained + practical_obtained (removes inconsistency). |
| `remarks` | text | NULL |  |  |
| `entered_by` | uuid | NOT NULL |  |  |
| `approved_by` | uuid | NULL |  |  |
| `approved_at` | timestamptz | NULL |  |  |
| `approval_status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_marks_approved_by` | approved_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_marks_enrollment` | enrollment_id, student_id | `enrollments`(id, student_id) | 1:N (one-to-many) | RESTRICT |
| `fk_marks_entered_by` | entered_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_marks_exam_subject` | exam_paper_id | `exam_papers`(id) | 1:N (one-to-many) | CASCADE |
| `fk_marks_student` | student_id | `students`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_marks_enrollment` | `btree (enrollment_id)` |
| `ix_marks_student` | `btree (student_id)` |
| `uq_marks` | `btree (exam_paper_id, enrollment_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_marks_absent` | `CHECK ((((attendance_status)::text = 'present'::text) OR ((theory_obtained IS NULL) AND (practical_obtained IS NULL))))` |
| `ck_marks_approval` | `CHECK (((approval_status)::text = ANY ((ARRAY['draft'::character varying, 'submitted'::character varying, 'approved'::character varying, 'rejected'::character varying, 'locked'::character varying])::text[])))` |
| `ck_marks_attendance` | `CHECK (((attendance_status)::text = ANY ((ARRAY['present'::character varying, 'absent'::character varying, 'exempt'::character varying])::text[])))` |
| `ck_marks_values` | `CHECK ((((theory_obtained IS NULL) OR (theory_obtained >= (0)::numeric)) AND ((practical_obtained IS NULL) OR (practical_obtained >= (0)::numeric))))` |
| `uq_marks` | `UNIQUE (exam_paper_id, enrollment_id)` |

**Triggers**: `trg_marks_check` → `check_student_marks()`, `trg_marks_updated_at` → `set_updated_at()`

---

## messages

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `messages` |
| Purpose | Messages inside a thread. Sender must be a participant (application + trigger check). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `conversation_id` | uuid | NOT NULL |  |  |
| `sender_id` | uuid | NOT NULL |  |  |
| `message` | text | NOT NULL |  |  |
| `attachment_path` | text | NULL |  |  |
| `sent_at` | timestamptz | NOT NULL | `now()` |  |
| `edited_at` | timestamptz | NULL |  |  |
| `deleted_at` | timestamptz | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_messages_sender` | sender_id | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_messages_thread` | conversation_id | `conversations`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_messages_thread` | `btree (conversation_id, sent_at DESC)` |

**Triggers**: `trg_messages_sender` → `check_message_sender()`

---

## migrations

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `migrations` |
| Purpose | NEW. Migrations applied to this school schema. Latest version is mirrored in master.school_schemas.schema_version. |
| Primary Key | `version` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `version` | varchar(30) | NOT NULL |  |  |
| `description` | varchar(255) | NOT NULL |  |  |
| `checksum` | varchar(128) | NULL |  |  |
| `applied_at` | timestamptz | NOT NULL | `now()` |  |

---

## notification_preferences

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `notification_preferences` |
| Purpose | Per-user opt-in/out per event and channel. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `event_key` | varchar(100) | NOT NULL |  |  |
| `channel` | varchar(10) | NOT NULL |  |  |
| `is_enabled` | boolean | NOT NULL | `true` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_notification_preferences_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_notification_preferences` | `btree (user_id, event_key, channel)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_notification_preferences_channel` | `CHECK (((channel)::text = ANY ((ARRAY['in_app'::character varying, 'push'::character varying, 'sms'::character varying, 'whatsapp'::character varying, 'email'::character varying])::text[])))` |
| `uq_notification_preferences` | `UNIQUE (user_id, event_key, channel)` |

**Triggers**: `trg_notification_preferences_updated_at` → `set_updated_at()`

---

## notification_templates

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `notification_templates` |
| Purpose | Message templates per event, channel and language (en, ur ...). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `template_key` | varchar(100) | NOT NULL |  |  |
| `channel` | varchar(10) | NOT NULL |  |  |
| `language` | varchar(10) | NOT NULL | `'en'::character varying` |  |
| `title_template` | varchar(255) | NULL |  |  |
| `body_template` | text | NOT NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Indexes**

| Name | Definition |
|---|---|
| `uq_notification_templates` | `btree (template_key, channel, language)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_notification_templates_channel` | `CHECK (((channel)::text = ANY ((ARRAY['in_app'::character varying, 'push'::character varying, 'sms'::character varying, 'whatsapp'::character varying, 'email'::character varying])::text[])))` |
| `uq_notification_templates` | `UNIQUE (template_key, channel, language)` |

**Triggers**: `trg_notification_templates_updated_at` → `set_updated_at()`

---

## notifications

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `notifications` |
| Purpose | In-app notification inbox per user (high volume; prune via retention_rules). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `title` | varchar(200) | NOT NULL |  |  |
| `body` | text | NOT NULL |  |  |
| `notification_type` | varchar(50) | NOT NULL |  |  |
| `reference_type` | varchar(60) | NULL |  |  |
| `reference_id` | uuid | NULL |  |  |
| `read_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_notifications_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `delivery_logs`.notification_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_notifications_unread` | `btree (user_id) WHERE (read_at IS NULL)` |
| `ix_notifications_user` | `btree (user_id, created_at DESC)` |

---

## online_payments

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `online_payments` |
| Purpose | Online gateway attempts (JazzCash, Easypaisa, cards...). A fee_payment is created only after a verified callback. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `payment_id` | uuid | NULL |  |  |
| `invoice_id` | uuid | NULL |  |  |
| `provider` | varchar(30) | NOT NULL |  |  |
| `provider_transaction_id` | varchar(150) | NULL |  |  |
| `request_reference` | varchar(100) | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'initiated'::character varying` |  |
| `verified_at` | timestamptz | NULL |  |  |
| `raw_response` | jsonb | NULL |  | Gateway payload; must be stripped of card/PII data before storage. |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_online_payments_invoice` | invoice_id | `invoices`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_online_payments_payment` | payment_id | `payments`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_online_payments_invoice` | `btree (invoice_id) WHERE (invoice_id IS NOT NULL)` |
| `ix_online_payments_payment` | `btree (payment_id) WHERE (payment_id IS NOT NULL)` |
| `uq_online_payments_provider_txn` | `btree (provider, provider_transaction_id) WHERE (provider_transaction_id IS NOT NULL)` (unique) |
| `uq_online_payments_request` | `btree (provider, request_reference)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_online_payments_amount` | `CHECK ((amount > (0)::numeric))` |
| `ck_online_payments_status` | `CHECK (((status)::text = ANY ((ARRAY['initiated'::character varying, 'pending'::character varying, 'succeeded'::character varying, 'failed'::character varying, 'cancelled'::character varying, 'expired'::character varying])::text[])))` |
| `uq_online_payments_request` | `UNIQUE (provider, request_reference)` |

**Triggers**: `trg_online_payments_updated_at` → `set_updated_at()`

---

## otp_codes

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `otp_codes` |
| Purpose | NEW. OTP / magic-link / reset tokens (hashed) backing email_verified_at, phone_verified_at and password resets. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `purpose` | varchar(30) | NOT NULL |  |  |
| `channel` | varchar(10) | NOT NULL |  |  |
| `token_hash` | varchar(128) | NOT NULL |  |  |
| `attempts` | smallint | NOT NULL | `0` |  |
| `expires_at` | timestamptz | NOT NULL |  |  |
| `consumed_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_otp_codes_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_otp_codes_user` | `btree (user_id, purpose, created_at DESC)` |
| `uq_otp_codes_hash` | `btree (token_hash)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_otp_codes_attempts` | `CHECK (((attempts >= 0) AND (attempts <= 20)))` |
| `ck_otp_codes_channel` | `CHECK (((channel)::text = ANY ((ARRAY['email'::character varying, 'sms'::character varying, 'whatsapp'::character varying])::text[])))` |
| `ck_otp_codes_purpose` | `CHECK (((purpose)::text = ANY ((ARRAY['email_verification'::character varying, 'phone_verification'::character varying, 'password_reset'::character varying, 'invitation'::character varying, 'login_otp'::character varying])::text[])))` |
| `uq_otp_codes_hash` | `UNIQUE (token_hash)` |

---

## parents

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `parents` |
| Purpose | Parent/guardian persons (1:1 with a users login). Linked to students through guardians. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `occupation` | varchar(100) | NULL |  |  |
| `workplace` | varchar(150) | NULL |  |  |
| `cnic_number` | varchar(15) | NULL |  | Sensitive (NADRA CNIC). Restrict access. |
| `address` | text | NULL |  |  |
| `preferred_language` | varchar(10) | NOT NULL | `'en'::character varying` |  |
| `notification_preference` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |
| `deleted_at` | timestamptz | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_parents_user` | user_id | `users`(id) | 1:1 (one-to-zero-or-one) | RESTRICT |

**Referenced by:** `guardians`.parent_id, `leave_requests`.parent_id, `payments`.paid_by_parent_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_parents_cnic` | `btree (cnic_number) WHERE ((cnic_number IS NOT NULL) AND (deleted_at IS NULL))` (unique) |
| `uq_parents_user` | `btree (user_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_parents_cnic` | `CHECK (((cnic_number IS NULL) OR ((cnic_number)::text ~ '^[0-9]{5}-?[0-9]{7}-?[0-9]$'::text)))` |
| `uq_parents_user` | `UNIQUE (user_id)` |

**Triggers**: `trg_parents_updated_at` → `set_updated_at()`

---

## payment_allocations

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `payment_allocations` |
| Purpose | Splits a payment across invoices (M:N payments <-> invoices). Sum per payment <= payment.amount (trigger). |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `invoices` and `payments` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `payment_id` | uuid | NOT NULL |  |  |
| `invoice_id` | uuid | NOT NULL |  |  |
| `allocated_amount` | numeric(12,2) | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_payment_allocations_invoice` | invoice_id | `invoices`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_payment_allocations_payment` | payment_id | `payments`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_payment_allocations_invoice` | `btree (invoice_id)` |
| `uq_payment_allocations` | `btree (payment_id, invoice_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_payment_allocations_amount` | `CHECK ((allocated_amount > (0)::numeric))` |
| `uq_payment_allocations` | `UNIQUE (payment_id, invoice_id)` |

**Triggers**: `trg_payment_allocations_change` → `on_payment_allocation_change()`

---

## payment_reminders

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `payment_reminders` |
| Purpose | Scheduled payment reminders per invoice. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `invoice_id` | uuid | NOT NULL |  |  |
| `reminder_type` | varchar(20) | NOT NULL |  |  |
| `channel` | varchar(10) | NOT NULL | `'sms'::character varying` |  |
| `scheduled_at` | timestamptz | NOT NULL |  |  |
| `sent_at` | timestamptz | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'scheduled'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_payment_reminders_invoice` | invoice_id | `invoices`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_payment_reminders_due` | `btree (scheduled_at) WHERE ((status)::text = 'scheduled'::text)` |
| `ix_payment_reminders_invoice` | `btree (invoice_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_payment_reminders_channel` | `CHECK (((channel)::text = ANY ((ARRAY['sms'::character varying, 'whatsapp'::character varying, 'email'::character varying, 'push'::character varying, 'in_app'::character varying])::text[])))` |
| `ck_payment_reminders_status` | `CHECK (((status)::text = ANY ((ARRAY['scheduled'::character varying, 'sent'::character varying, 'failed'::character varying, 'cancelled'::character varying])::text[])))` |
| `ck_payment_reminders_type` | `CHECK (((reminder_type)::text = ANY ((ARRAY['before_due'::character varying, 'on_due'::character varying, 'overdue'::character varying, 'final_notice'::character varying])::text[])))` |

---

## payments

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `payments` |
| Purpose | Money received. Confirmed payments are immutable (trigger); corrections use refunds / status reversed. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `receipt_number` | varchar(40) | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL |  |  |
| `payment_date` | timestamptz | NOT NULL | `now()` |  |
| `payment_method` | varchar(20) | NOT NULL |  |  |
| `transaction_reference` | varchar(100) | NULL |  |  |
| `provider_reference` | varchar(150) | NULL |  |  |
| `collected_by` | uuid | NULL |  | Cashier for counter payments; NULL allowed for online gateway payments. |
| `paid_by_parent_id` | uuid | NULL |  | NEW. Parent who paid via the parent app (guardians.can_pay_fees must be true - application check). |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `notes` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_payments_collected_by` | collected_by | `users`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_payments_parent` | paid_by_parent_id | `parents`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_payments_student` | student_id | `students`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `online_payments`.payment_id, `payment_allocations`.payment_id, `refunds`.payment_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_payments_date` | `btree (payment_date) WHERE ((status)::text = 'confirmed'::text)` |
| `ix_payments_parent` | `btree (paid_by_parent_id) WHERE (paid_by_parent_id IS NOT NULL)` |
| `ix_payments_student` | `btree (student_id, payment_date DESC)` |
| `uq_payments_provider_ref` | `btree (payment_method, provider_reference) WHERE (provider_reference IS NOT NULL)` (unique) |
| `uq_payments_receipt` | `btree (receipt_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_payments_amount` | `CHECK ((amount > (0)::numeric))` |
| `ck_payments_collector` | `CHECK (((collected_by IS NOT NULL) OR ((payment_method)::text <> ALL ((ARRAY['cash'::character varying, 'cheque'::character varying])::text[]))))` |
| `ck_payments_method` | `CHECK (((payment_method)::text = ANY ((ARRAY['cash'::character varying, 'bank_deposit'::character varying, 'bank_transfer'::character varying, 'cheque'::character varying, 'card'::character varying, 'jazzcash'::character varying, 'easypaisa'::character varying, 'raast'::character varying, 'online_other'::character varying])::text[])))` |
| `ck_payments_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying, 'failed'::character varying, 'cancelled'::character varying, 'refunded'::character varying, 'partially_refunded'::character varying, 'reversed'::character varying])::text[])))` |
| `uq_payments_receipt` | `UNIQUE (receipt_number)` |

**Triggers**: `trg_payments_protect` → `protect_fee_payment()`, `trg_payments_status` → `on_fee_payment_status_change()`, `trg_payments_updated_at` → `set_updated_at()`

---

## payroll_runs

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `payroll_runs` |
| Purpose | Monthly payroll batch, school-wide (branch_id NULL) or per branch. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `payroll_month` | smallint | NOT NULL |  |  |
| `payroll_year` | smallint | NOT NULL |  |  |
| `branch_id` | uuid | NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `generated_by` | uuid | NOT NULL |  |  |
| `approved_by` | uuid | NULL |  |  |
| `approved_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_payroll_runs_approved_by` | approved_by | `users`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_payroll_runs_branch` | branch_id | `branches`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_payroll_runs_generated_by` | generated_by | `users`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `payslips`.payroll_run_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_payroll_runs` | `btree (payroll_year, payroll_month, branch_id) NULLS NOT DISTINCT` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_payroll_runs_approval` | `CHECK ((((status)::text <> ALL ((ARRAY['approved'::character varying, 'paid'::character varying])::text[])) OR (approved_by IS NOT NULL)))` |
| `ck_payroll_runs_dates` | `CHECK ((end_date >= start_date))` |
| `ck_payroll_runs_month` | `CHECK (((payroll_month >= 1) AND (payroll_month <= 12)))` |
| `ck_payroll_runs_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'processing'::character varying, 'pending_approval'::character varying, 'approved'::character varying, 'paid'::character varying, 'cancelled'::character varying])::text[])))` |
| `ck_payroll_runs_year` | `CHECK (((payroll_year >= 2000) AND (payroll_year <= 2100)))` |
| `uq_payroll_runs` | `UNIQUE NULLS NOT DISTINCT (payroll_year, payroll_month, branch_id)` |

**Triggers**: `trg_payroll_runs_updated_at` → `set_updated_at()`

---

## payslip_adjustments

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `payslip_adjustments` |
| Purpose | Itemised one-off changes on a payslip. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `payslip_id` | uuid | NOT NULL |  |  |
| `adjustment_type` | varchar(20) | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL |  |  |
| `description` | text | NOT NULL |  |  |
| `created_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_payslip_adjustments_created_by` | created_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_payslip_adjustments_item` | payslip_id | `payslips`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_payslip_adjustments_item` | `btree (payslip_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_payslip_adjustments_amount` | `CHECK ((amount > (0)::numeric))` |
| `ck_payslip_adjustments_type` | `CHECK (((adjustment_type)::text = ANY ((ARRAY['bonus'::character varying, 'arrears'::character varying, 'overtime'::character varying, 'advance_recovery'::character varying, 'loan_recovery'::character varying, 'leave_deduction'::character varying, 'tax'::character varying, 'other_addition'::character varying, 'other_deduction'::character varying])::text[])))` |

---

## payslip_files

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `payslip_files` |
| Purpose | Generated payslips and related PDFs. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `payslip_id` | uuid | NOT NULL |  |  |
| `document_type` | varchar(30) | NOT NULL |  |  |
| `file_path` | text | NOT NULL |  |  |
| `generated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_payslip_files_item` | payslip_id | `payslips`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_payslip_files` | `btree (payslip_id, document_type)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_payslip_files_type` | `CHECK (((document_type)::text = ANY ((ARRAY['payslip'::character varying, 'bank_advice'::character varying, 'tax_certificate'::character varying, 'other'::character varying])::text[])))` |
| `uq_payslip_files` | `UNIQUE (payslip_id, document_type)` |

---

## payslips

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `payslips` |
| Purpose | Payslip line per employee per run. Amounts are a snapshot; adjustments are folded into allowances/deductions/overtime. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `employees` and `payroll_runs` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `payroll_run_id` | uuid | NOT NULL |  |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `basic_salary` | numeric(12,2) | NOT NULL |  |  |
| `allowances` | numeric(12,2) | NOT NULL | `0` |  |
| `overtime` | numeric(12,2) | NOT NULL | `0` |  |
| `deductions` | numeric(12,2) | NOT NULL | `0` |  |
| `net_salary` | numeric(12,2) | NULL | GENERATED: `(((basic_salary + allowances) + overtime) - deductions)` | Generated: basic + allowances + overtime - deductions. |
| `payment_status` | varchar(20) | NOT NULL | `'unpaid'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_payslips_employee` | employee_id | `employees`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_payslips_run` | payroll_run_id | `payroll_runs`(id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `payslip_adjustments`.payslip_id, `payslip_files`.payslip_id, `salary_payments`.payslip_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_payslips_employee` | `btree (employee_id)` |
| `uq_payslips` | `btree (payroll_run_id, employee_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_payslips_amounts` | `CHECK (((basic_salary >= (0)::numeric) AND (allowances >= (0)::numeric) AND (overtime >= (0)::numeric) AND (deductions >= (0)::numeric)))` |
| `ck_payslips_status` | `CHECK (((payment_status)::text = ANY ((ARRAY['unpaid'::character varying, 'partially_paid'::character varying, 'paid'::character varying, 'on_hold'::character varying])::text[])))` |
| `uq_payslips` | `UNIQUE (payroll_run_id, employee_id)` |

**Triggers**: `trg_payslips_updated_at` → `set_updated_at()`

---

## period_attendance

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `period_attendance` |
| Purpose | Per-period marks under a daily attendance row (1:N). |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `attendance` and `attendance_periods` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `attendance_id` | uuid | NOT NULL |  |  |
| `attendance_period_id` | uuid | NOT NULL |  |  |
| `status` | varchar(10) | NOT NULL |  |  |
| `marked_by` | uuid | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_period_attendance_attendance` | attendance_id | `attendance`(id) | 1:N (one-to-many) | CASCADE |
| `fk_period_attendance_marked_by` | marked_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_period_attendance_period` | attendance_period_id | `attendance_periods`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `uq_period_attendance` | `btree (attendance_id, attendance_period_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_period_attendance_status` | `CHECK (((status)::text = ANY ((ARRAY['present'::character varying, 'absent'::character varying, 'late'::character varying, 'leave'::character varying])::text[])))` |
| `uq_period_attendance` | `UNIQUE (attendance_id, attendance_period_id)` |

---

## permissions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `permissions` |
| Purpose | Atomic permissions (students.view, fees.refund, exams.publish ...). Seeded from code; identical keys in every tenant. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `module` | varchar(50) | NOT NULL |  |  |
| `submodule` | varchar(50) | NULL |  |  |
| `permission_key` | varchar(100) | NOT NULL |  |  |
| `permission_name` | varchar(150) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `is_sensitive` | boolean | NOT NULL | `false` | NEW. Marks permissions guarding private data (students.medical.view, students.bform.view, payroll.view). |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `role_permissions`.permission_id, `user_permissions`.permission_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_permissions_module` | `btree (module, submodule)` |
| `uq_permissions_key` | `btree (permission_key)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_permissions_key` | `CHECK (((permission_key)::text ~ '^[a-z0-9_]+(\.[a-z0-9_]+)+$'::text))` |
| `uq_permissions_key` | `UNIQUE (permission_key)` |

---

## promotions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `promotions` |
| Purpose | Links an old enrollment to the next one. Composite FKs ensure both enrollments belong to the same student. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `old_enrollment_id` | uuid | NOT NULL |  |  |
| `new_enrollment_id` | uuid | NOT NULL |  |  |
| `promotion_type` | varchar(20) | NOT NULL | `'promoted'::character varying` |  |
| `promotion_date` | date | NOT NULL |  |  |
| `promoted_by` | uuid | NOT NULL |  |  |
| `remarks` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_promotions_new` | new_enrollment_id, student_id | `enrollments`(id, student_id) | 1:N (one-to-many) | RESTRICT |
| `fk_promotions_old` | old_enrollment_id, student_id | `enrollments`(id, student_id) | 1:N (one-to-many) | RESTRICT |
| `fk_promotions_promoted_by` | promoted_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_promotions_student` | student_id | `students`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_promotions_student` | `btree (student_id)` |
| `uq_promotions_new` | `btree (new_enrollment_id)` (unique) |
| `uq_promotions_old` | `btree (old_enrollment_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_promotions_distinct` | `CHECK ((old_enrollment_id <> new_enrollment_id))` |
| `ck_promotions_type` | `CHECK (((promotion_type)::text = ANY ((ARRAY['promoted'::character varying, 'detained'::character varying, 'double_promoted'::character varying])::text[])))` |
| `uq_promotions_new` | `UNIQUE (new_enrollment_id)` |
| `uq_promotions_old` | `UNIQUE (old_enrollment_id)` |

---

## published_results

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `published_results` |
| Purpose | Publishing results of an exam to parents for a class/section. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `classes` and `exams` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `exam_id` | uuid | NOT NULL |  |  |
| `class_id` | uuid | NOT NULL |  |  |
| `section_id` | uuid | NULL |  |  |
| `published_by` | uuid | NOT NULL |  |  |
| `published_at` | timestamptz | NOT NULL | `now()` |  |
| `status` | varchar(20) | NOT NULL | `'published'::character varying` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_published_results_class` | class_id | `classes`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_published_results_exam` | exam_id | `exams`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_published_results_published_by` | published_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_published_results_section` | section_id, class_id | `sections`(id, class_id) | 0..1:N (optional one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `uq_published_results` | `btree (exam_id, class_id, section_id) NULLS NOT DISTINCT` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_published_results_status` | `CHECK (((status)::text = ANY ((ARRAY['scheduled'::character varying, 'published'::character varying, 'withdrawn'::character varying])::text[])))` |
| `uq_published_results` | `UNIQUE NULLS NOT DISTINCT (exam_id, class_id, section_id)` |

---

## purchase_order_items

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `purchase_order_items` |
| Purpose | Lines of a purchase order. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `items` and `purchase_orders` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `purchase_order_id` | uuid | NOT NULL |  |  |
| `item_id` | uuid | NOT NULL |  |  |
| `quantity` | numeric(12,2) | NOT NULL |  |  |
| `unit_price` | numeric(12,2) | NOT NULL |  |  |
| `line_total` | numeric(14,2) | NULL | GENERATED: `round((quantity * unit_price), 2)` |  |
| `received_quantity` | numeric(12,2) | NOT NULL | `0` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_purchase_order_items_item` | item_id | `items`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_purchase_order_items_order` | purchase_order_id | `purchase_orders`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_purchase_order_items_item` | `btree (item_id)` |
| `uq_purchase_order_items` | `btree (purchase_order_id, item_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_purchase_order_items_values` | `CHECK (((quantity > (0)::numeric) AND (unit_price >= (0)::numeric) AND (received_quantity >= (0)::numeric) AND (received_quantity <= quantity)))` |
| `uq_purchase_order_items` | `UNIQUE (purchase_order_id, item_id)` |

**Triggers**: `trg_purchase_order_items_total` → `recalc_purchase_order_total()`

---

## purchase_orders

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `purchase_orders` |
| Purpose | Procurement orders. total_amount is maintained from purchase_order_items by trigger. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `order_number` | varchar(30) | NOT NULL |  |  |
| `supplier_id` | uuid | NOT NULL |  |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `order_date` | date | NOT NULL | `CURRENT_DATE` |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `total_amount` | numeric(12,2) | NOT NULL | `0` |  |
| `created_by` | uuid | NULL |  |  |
| `approved_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_purchase_orders_approved_by` | approved_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_purchase_orders_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_purchase_orders_created_by` | created_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_purchase_orders_supplier` | supplier_id | `suppliers`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `purchase_order_items`.purchase_order_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_purchase_orders_supplier` | `btree (supplier_id, order_date DESC)` |
| `uq_purchase_orders_number` | `btree (order_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_purchase_orders_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'submitted'::character varying, 'approved'::character varying, 'ordered'::character varying, 'partially_received'::character varying, 'received'::character varying, 'cancelled'::character varying])::text[])))` |
| `ck_purchase_orders_total` | `CHECK ((total_amount >= (0)::numeric))` |
| `uq_purchase_orders_number` | `UNIQUE (order_number)` |

**Triggers**: `trg_purchase_orders_updated_at` → `set_updated_at()`

---

## receipt_templates

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `receipt_templates` |
| Purpose | Layouts for printed vouchers/receipts (one default). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `template_name` | varchar(100) | NOT NULL |  |  |
| `template_configuration` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `is_default` | boolean | NOT NULL | `false` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Indexes**

| Name | Definition |
|---|---|
| `uq_receipt_templates_default` | `btree (is_default) WHERE is_default` (unique) |
| `uq_receipt_templates_name` | `btree (template_name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_receipt_templates_name` | `UNIQUE (template_name)` |

**Triggers**: `trg_receipt_templates_updated_at` → `set_updated_at()`

---

## refunds

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `refunds` |
| Purpose | Refunds against a payment (1:N). Total refunds <= payment amount (trigger). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `payment_id` | uuid | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL |  |  |
| `refund_date` | date | NOT NULL |  |  |
| `refund_method` | varchar(20) | NULL |  |  |
| `refund_reason` | text | NOT NULL |  |  |
| `approved_by` | uuid | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_refunds_approved_by` | approved_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_refunds_payment` | payment_id | `payments`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_refunds_payment` | `btree (payment_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_refunds_amount` | `CHECK ((amount > (0)::numeric))` |
| `ck_refunds_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'approved'::character varying, 'processed'::character varying, 'rejected'::character varying])::text[])))` |

**Triggers**: `trg_refunds_total` → `check_fee_refund_total()`, `trg_refunds_updated_at` → `set_updated_at()`

---

## report_cards

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `report_cards` |
| Purpose | Computed result snapshot per student per exam (deliberately denormalised: a published result must not change if marks are later edited). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `exam_id` | uuid | NOT NULL |  |  |
| `student_id` | uuid | NOT NULL |  |  |
| `enrollment_id` | uuid | NOT NULL |  |  |
| `total_marks` | numeric(8,2) | NOT NULL |  |  |
| `obtained_marks` | numeric(8,2) | NOT NULL |  |  |
| `percentage` | numeric(5,2) | NOT NULL |  |  |
| `grade` | varchar(5) | NULL |  |  |
| `position` | integer | NULL |  |  |
| `attendance_summary` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `remarks` | text | NULL |  |  |
| `file_path` | text | NULL |  |  |
| `generated_at` | timestamptz | NOT NULL | `now()` |  |
| `generated_by` | uuid | NOT NULL |  |  |
| `published_at` | timestamptz | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'generated'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_report_cards_enrollment` | enrollment_id, student_id | `enrollments`(id, student_id) | 1:N (one-to-many) | RESTRICT |
| `fk_report_cards_exam` | exam_id | `exams`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_report_cards_generated_by` | generated_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_report_cards_student` | student_id | `students`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_report_cards_student` | `btree (student_id, generated_at DESC)` |
| `uq_report_cards` | `btree (exam_id, enrollment_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_report_cards_marks` | `CHECK (((total_marks > (0)::numeric) AND (obtained_marks >= (0)::numeric) AND (obtained_marks <= total_marks)))` |
| `ck_report_cards_percentage` | `CHECK (((percentage >= (0)::numeric) AND (percentage <= (100)::numeric)))` |
| `ck_report_cards_position` | `CHECK ((("position" IS NULL) OR ("position" > 0)))` |
| `ck_report_cards_published` | `CHECK ((((status)::text <> 'published'::text) OR (published_at IS NOT NULL)))` |
| `ck_report_cards_status` | `CHECK (((status)::text = ANY ((ARRAY['generated'::character varying, 'reviewed'::character varying, 'published'::character varying, 'withheld'::character varying, 'revoked'::character varying])::text[])))` |
| `uq_report_cards` | `UNIQUE (exam_id, enrollment_id)` |

**Triggers**: `trg_report_cards_updated_at` → `set_updated_at()`

---

## retention_rules

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `retention_rules` |
| Purpose | Retention rules applied by a scheduled job (e.g. gps_logs 90 days, notifications 365 days). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `entity_type` | varchar(60) | NOT NULL |  |  |
| `retention_period_days` | integer | NOT NULL |  |  |
| `action_after_expiry` | varchar(20) | NOT NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Indexes**

| Name | Definition |
|---|---|
| `uq_retention_rules_entity` | `btree (entity_type)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_retention_rules_action` | `CHECK (((action_after_expiry)::text = ANY ((ARRAY['delete'::character varying, 'anonymize'::character varying, 'archive'::character varying])::text[])))` |
| `ck_retention_rules_days` | `CHECK ((retention_period_days > 0))` |
| `uq_retention_rules_entity` | `UNIQUE (entity_type)` |

**Triggers**: `trg_retention_rules_updated_at` → `set_updated_at()`

---

## role_permissions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `role_permissions` |
| Purpose | Junction roles <-> permissions (M:N). |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `permissions` and `roles` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `role_id` | uuid | NOT NULL |  |  |
| `permission_id` | uuid | NOT NULL |  |  |
| `allowed` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_role_permissions_permission` | permission_id | `permissions`(id) | 1:N (one-to-many) | CASCADE |
| `fk_role_permissions_role` | role_id | `roles`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_role_permissions_permission` | `btree (permission_id)` |
| `uq_role_permissions` | `btree (role_id, permission_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_role_permissions` | `UNIQUE (role_id, permission_id)` |

---

## roles

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `roles` |
| Purpose | School roles: seeded system roles (school-owner, school-admin, principal, teacher, accountant, parent ...) plus custom roles. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `slug` | varchar(100) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `is_system_role` | boolean | NOT NULL | `false` |  |
| `is_editable` | boolean | NOT NULL | `true` |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_roles_created_by` | created_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `role_permissions`.role_id, `user_roles`.role_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_roles_slug` | `btree (slug)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_roles_slug` | `CHECK (((slug)::text ~ '^[a-z0-9_-]+$'::text))` |
| `uq_roles_slug` | `UNIQUE (slug)` |

**Triggers**: `trg_roles_updated_at` → `set_updated_at()`

---

## rooms

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `rooms` |
| Purpose | Physical rooms per branch. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `room_name` | varchar(50) | NOT NULL |  |  |
| `room_type` | varchar(20) | NOT NULL | `'classroom'::character varying` |  |
| `capacity` | smallint | NOT NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_rooms_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `exam_schedules`.room_id, `timetable_slots`.room_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_rooms_name` | `btree (branch_id, room_name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_rooms_capacity` | `CHECK ((capacity > 0))` |
| `ck_rooms_type` | `CHECK (((room_type)::text = ANY ((ARRAY['classroom'::character varying, 'lab'::character varying, 'computer_lab'::character varying, 'library'::character varying, 'hall'::character varying, 'playground'::character varying, 'other'::character varying])::text[])))` |
| `uq_rooms_name` | `UNIQUE (branch_id, room_name)` |

**Triggers**: `trg_rooms_updated_at` → `set_updated_at()`

---

## route_stops

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `route_stops` |
| Purpose | Ordered stops of a route. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `route_id` | uuid | NOT NULL |  |  |
| `stop_name` | varchar(150) | NOT NULL |  |  |
| `latitude` | numeric(9,6) | NULL |  |  |
| `longitude` | numeric(9,6) | NULL |  |  |
| `sequence` | smallint | NOT NULL |  |  |
| `pickup_time` | time | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_route_stops_route` | route_id | `routes`(id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `student_transport`.dropoff_stop_id, route_id, `student_transport`.pickup_stop_id, route_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_route_stops_id_route` | `btree (id, route_id)` (unique) |
| `uq_route_stops_sequence` | `btree (route_id, sequence)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_route_stops_coords` | `CHECK ((((latitude IS NULL) OR ((latitude >= ('-90'::integer)::numeric) AND (latitude <= (90)::numeric))) AND ((longitude IS NULL) OR ((longitude >= ('-180'::integer)::numeric) AND (longitude <= (180)::numeric)))))` |
| `uq_route_stops_id_route` | `UNIQUE (id, route_id)` |
| `uq_route_stops_sequence` | `UNIQUE (route_id, sequence)` |

---

## routes

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `routes` |
| Purpose | Bus routes. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `route_name` | varchar(100) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'active'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_routes_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `route_stops`.route_id, `student_transport`.route_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_routes_name` | `btree (branch_id, route_name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_routes_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'inactive'::character varying])::text[])))` |
| `uq_routes_name` | `UNIQUE (branch_id, route_name)` |

**Triggers**: `trg_routes_updated_at` → `set_updated_at()`

---

## salaries

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `salaries` |
| Purpose | Effective-dated salary per employee = salary history. Overlap rejected by trigger. Views employee_salary_history / current_salaries expose the former shapes. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `basic_salary` | numeric(12,2) | NOT NULL |  |  |
| `allowances` | numeric(12,2) | NOT NULL | `0` |  |
| `deductions` | numeric(12,2) | NOT NULL | `0` |  |
| `effective_from` | date | NOT NULL |  |  |
| `effective_to` | date | NULL |  |  |
| `reason` | text | NULL |  |  |
| `changed_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_salaries_changed_by` | changed_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_salaries_employee` | employee_id | `employees`(id) | 1:N (one-to-many) — at most one child where (effective_to IS NULL) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `uq_salaries` | `btree (employee_id, effective_from)` (unique) |
| `uq_salaries_open` | `btree (employee_id) WHERE (effective_to IS NULL)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_salaries_amounts` | `CHECK (((basic_salary >= (0)::numeric) AND (allowances >= (0)::numeric) AND (deductions >= (0)::numeric)))` |
| `ck_salaries_dates` | `CHECK (((effective_to IS NULL) OR (effective_to >= effective_from)))` |
| `uq_salaries` | `UNIQUE (employee_id, effective_from)` |

**Triggers**: `trg_salaries_overlap` → `check_salary_overlap()`

---

## salary_components

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `salary_components` |
| Purpose | Allowance/deduction catalogue (House Rent, Medical, EOBI, Income Tax ...). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `component_type` | varchar(10) | NOT NULL |  |  |
| `calculation_type` | varchar(20) | NOT NULL |  |  |
| `default_amount` | numeric(12,2) | NOT NULL | `0` |  |
| `is_taxable` | boolean | NOT NULL | `true` |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `salary_items`.salary_component_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_salary_components_name` | `btree (name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_salary_components_amount` | `CHECK ((default_amount >= (0)::numeric))` |
| `ck_salary_components_calc` | `CHECK (((calculation_type)::text = ANY ((ARRAY['fixed'::character varying, 'percentage_of_basic'::character varying, 'per_day'::character varying, 'manual'::character varying])::text[])))` |
| `ck_salary_components_type` | `CHECK (((component_type)::text = ANY ((ARRAY['allowance'::character varying, 'deduction'::character varying])::text[])))` |
| `uq_salary_components_name` | `UNIQUE (name)` |

---

## salary_items

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `salary_items` |
| Purpose | Component amounts per employee over time (detail behind salaries totals). |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `employees` and `salary_components` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `salary_component_id` | uuid | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL |  |  |
| `effective_from` | date | NOT NULL |  |  |
| `effective_to` | date | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_salary_items_component` | salary_component_id | `salary_components`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_salary_items_employee` | employee_id | `employees`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_salary_items_component` | `btree (salary_component_id)` |
| `uq_salary_items` | `btree (employee_id, salary_component_id, effective_from)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_salary_items_amount` | `CHECK ((amount >= (0)::numeric))` |
| `ck_salary_items_dates` | `CHECK (((effective_to IS NULL) OR (effective_to >= effective_from)))` |
| `uq_salary_items` | `UNIQUE (employee_id, salary_component_id, effective_from)` |

---

## salary_payments

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `salary_payments` |
| Purpose | Salary disbursements (1:N per payroll item to allow split payments). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `payslip_id` | uuid | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL |  |  |
| `payment_date` | date | NOT NULL |  |  |
| `payment_method` | varchar(20) | NOT NULL |  |  |
| `reference` | varchar(100) | NULL |  |  |
| `paid_by` | uuid | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_salary_payments_item` | payslip_id | `payslips`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_salary_payments_paid_by` | paid_by | `users`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_salary_payments_item` | `btree (payslip_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_salary_payments_amount` | `CHECK ((amount > (0)::numeric))` |
| `ck_salary_payments_method` | `CHECK (((payment_method)::text = ANY ((ARRAY['cash'::character varying, 'bank_transfer'::character varying, 'cheque'::character varying, 'online'::character varying])::text[])))` |

---

## school

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `school` |
| Purpose | Official identity of THIS school. Exactly one row (singleton column + unique). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `singleton` | boolean | NOT NULL | `true` |  |
| `school_name` | varchar(200) | NOT NULL |  |  |
| `short_name` | varchar(50) | NULL |  |  |
| `registration_number` | varchar(50) | NULL |  |  |
| `school_code` | varchar(30) | NOT NULL |  | Should equal master.schools.tenant_code (kept in sync by provisioning, no cross-DB FK). |
| `email` | varchar(255) | NOT NULL |  |  |
| `phone` | varchar(20) | NOT NULL |  |  |
| `alternate_phone` | varchar(20) | NULL |  |  |
| `website` | varchar(255) | NULL |  |  |
| `address` | text | NOT NULL |  |  |
| `province` | varchar(50) | NOT NULL |  |  |
| `district` | varchar(80) | NOT NULL |  |  |
| `city` | varchar(80) | NOT NULL |  |  |
| `postal_code` | varchar(10) | NULL |  |  |
| `country` | varchar(60) | NOT NULL | `'Pakistan'::character varying` |  |
| `timezone` | varchar(50) | NOT NULL | `'Asia/Karachi'::character varying` |  |
| `currency` | char(3) | NOT NULL | `'PKR'::bpchar` |  |
| `logo_file_id` | uuid | NULL |  |  |
| `established_date` | date | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'active'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_school_logo` | logo_file_id | `files`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `uq_school_code` | `btree (school_code)` (unique) |
| `uq_school_singleton` | `btree (singleton)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_school_currency` | `CHECK ((currency ~ '^[A-Z]{3}$'::text))` |
| `ck_school_singleton` | `CHECK (singleton)` |
| `ck_school_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'inactive'::character varying, 'suspended'::character varying])::text[])))` |
| `uq_school_code` | `UNIQUE (school_code)` |
| `uq_school_singleton` | `UNIQUE (singleton)` |

**Triggers**: `trg_school_updated_at` → `set_updated_at()`

---

## sections

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `sections` |
| Purpose | Sections of a class (A, B, Blue ...). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `class_id` | uuid | NOT NULL |  |  |
| `name` | varchar(30) | NOT NULL |  |  |
| `capacity` | smallint | NOT NULL | `40` |  |
| `class_teacher_id` | uuid | NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_sections_class` | class_id | `classes`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_sections_class_teacher` | class_teacher_id | `employees`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `attendance_periods`.section_id, class_id, `attendance_sheets`.section_id, class_id, `enrollments`.section_id, class_id, `exam_classes`.section_id, class_id, `exam_schedules`.section_id, `published_results`.section_id, class_id, `staff_tasks`.related_section_id, `teacher_subjects`.section_id, `timetables`.section_id, class_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_sections_class_teacher` | `btree (class_teacher_id)` |
| `uq_sections_id_class` | `btree (id, class_id)` (unique) |
| `uq_sections_name` | `btree (class_id, name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_sections_capacity` | `CHECK ((capacity > 0))` |
| `uq_sections_id_class` | `UNIQUE (id, class_id)` |
| `uq_sections_name` | `UNIQUE (class_id, name)` |

**Triggers**: `trg_sections_updated_at` → `set_updated_at()`

---

## sessions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `sessions` |
| Purpose | Academic years, e.g. 2026-2027. Exactly one may be current. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(30) | NOT NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NOT NULL |  |  |
| `is_current` | boolean | NOT NULL | `false` |  |
| `status` | varchar(20) | NOT NULL | `'planned'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `admissions`.session_id, `announcements`.session_id, `attendance_sheets`.session_id, `calendar_events`.session_id, `class_subjects`.session_id, `enrollments`.session_id, `exams`.session_id, `fee_structures`.session_id, `grading_scales`.session_id, `teacher_subjects`.session_id, `terms`.session_id, `timetables`.session_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_sessions_current` | `btree (is_current) WHERE is_current` (unique) |
| `uq_sessions_name` | `btree (name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_sessions_dates` | `CHECK ((end_date > start_date))` |
| `ck_sessions_status` | `CHECK (((status)::text = ANY ((ARRAY['planned'::character varying, 'active'::character varying, 'closed'::character varying, 'archived'::character varying])::text[])))` |
| `uq_sessions_name` | `UNIQUE (name)` |

**Triggers**: `trg_sessions_updated_at` → `set_updated_at()`

---

## settings

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `settings` |
| Purpose | Key/value configuration (admission no. format, invoice numbering, attendance rules ...). attendance_settings is a view over category = attendance. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `setting_key` | varchar(100) | NOT NULL |  |  |
| `setting_value` | jsonb | NOT NULL |  |  |
| `category` | varchar(50) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `updated_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_settings_updated_by` | updated_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_settings_category` | `btree (category)` |
| `uq_settings_key` | `btree (setting_key)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_settings_category` | `CHECK (((category)::text = ANY ((ARRAY['general'::character varying, 'attendance'::character varying, 'admission'::character varying, 'student'::character varying, 'fees'::character varying, 'exams'::character varying, 'results'::character varying, 'academic'::character varying, 'calendar'::character varying, 'parent_app'::character varying, 'teacher_app'::character varying, 'notifications'::character varying, 'payroll'::character varying, 'library'::character varying, 'transport'::character varying, 'security'::character varying])::text[])))` |
| `uq_settings_key` | `UNIQUE (setting_key)` |

**Triggers**: `trg_settings_updated_at` → `set_updated_at()`

---

## staff_attendance

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `staff_attendance` |
| Purpose | Daily staff attendance; one row per employee per date. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `attendance_date` | date | NOT NULL |  |  |
| `check_in` | timestamptz | NULL |  |  |
| `check_out` | timestamptz | NULL |  |  |
| `status` | varchar(20) | NOT NULL |  |  |
| `remarks` | text | NULL |  |  |
| `marked_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_staff_attendance_employee` | employee_id | `employees`(id) | 1:N (one-to-many) | CASCADE |
| `fk_staff_attendance_marked_by` | marked_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_staff_attendance_date` | `btree (attendance_date)` |
| `uq_staff_attendance` | `btree (employee_id, attendance_date)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_staff_attendance_status` | `CHECK (((status)::text = ANY ((ARRAY['present'::character varying, 'absent'::character varying, 'late'::character varying, 'leave'::character varying, 'half_day'::character varying, 'holiday'::character varying])::text[])))` |
| `ck_staff_attendance_times` | `CHECK (((check_out IS NULL) OR (check_in IS NULL) OR (check_out >= check_in)))` |
| `uq_staff_attendance` | `UNIQUE (employee_id, attendance_date)` |

**Triggers**: `trg_staff_attendance_updated_at` → `set_updated_at()`

---

## staff_tasks

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `staff_tasks` |
| Purpose | Temporary delegation of a task (e.g. admin enters attendance for an absent teacher, substitute teaching). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `task_type` | varchar(50) | NOT NULL |  |  |
| `assigned_to_user_id` | uuid | NOT NULL |  |  |
| `assigned_by_user_id` | uuid | NOT NULL |  |  |
| `related_teacher_id` | uuid | NULL |  |  |
| `related_class_id` | uuid | NULL |  |  |
| `related_section_id` | uuid | NULL |  |  |
| `related_date` | date | NULL |  |  |
| `reason` | text | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'assigned'::character varying` |  |
| `start_at` | timestamptz | NULL |  |  |
| `end_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_staff_tasks_assigned_by` | assigned_by_user_id | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_staff_tasks_assigned_to` | assigned_to_user_id | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_staff_tasks_class` | related_class_id | `classes`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_staff_tasks_section` | related_section_id | `sections`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_staff_tasks_teacher` | related_teacher_id | `employees`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `delegated_actions`.staff_task_id, `substitutions`.staff_task_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_staff_tasks_assignee` | `btree (assigned_to_user_id, status)` |
| `ix_staff_tasks_date` | `btree (related_date)` |
| `ix_staff_tasks_teacher` | `btree (related_teacher_id, related_date) WHERE (related_teacher_id IS NOT NULL)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_staff_tasks_status` | `CHECK (((status)::text = ANY ((ARRAY['assigned'::character varying, 'in_progress'::character varying, 'completed'::character varying, 'cancelled'::character varying, 'expired'::character varying])::text[])))` |
| `ck_staff_tasks_type` | `CHECK (((task_type)::text = ANY ((ARRAY['substitute_teaching'::character varying, 'attendance_entry'::character varying, 'marks_entry'::character varying, 'homework_entry'::character varying, 'invigilation'::character varying, 'other'::character varying])::text[])))` |
| `ck_staff_tasks_window` | `CHECK (((end_at IS NULL) OR (start_at IS NULL) OR (end_at > start_at)))` |

**Triggers**: `trg_staff_tasks_updated_at` → `set_updated_at()`

---

## stock_movements

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `stock_movements` |
| Purpose | Immutable stock ledger; quantity always positive, direction given by movement_type. Current stock = stock_levels. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `item_id` | uuid | NOT NULL |  |  |
| `store_id` | uuid | NOT NULL |  |  |
| `movement_type` | varchar(20) | NOT NULL |  |  |
| `quantity` | numeric(12,2) | NOT NULL |  |  |
| `unit_cost` | numeric(12,2) | NULL |  |  |
| `reference_type` | varchar(40) | NULL |  |  |
| `reference_id` | uuid | NULL |  |  |
| `notes` | text | NULL |  |  |
| `created_by` | uuid | NOT NULL |  |  |
| `movement_date` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_stock_movements_created_by` | created_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_stock_movements_item` | item_id | `items`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_stock_movements_location` | store_id | `stores`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_stock_movements_item` | `btree (item_id, store_id, movement_date)` |
| `ix_stock_movements_reference` | `btree (reference_type, reference_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_stock_movements_qty` | `CHECK ((quantity > (0)::numeric))` |
| `ck_stock_movements_type` | `CHECK (((movement_type)::text = ANY ((ARRAY['purchase_in'::character varying, 'issue_out'::character varying, 'transfer_in'::character varying, 'transfer_out'::character varying, 'return_in'::character varying, 'adjustment_in'::character varying, 'adjustment_out'::character varying, 'write_off'::character varying])::text[])))` |

**Triggers**: `trg_stock_movements_append_only` → `prevent_modification()`

---

## stores

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `stores` |
| Purpose | Stores/storerooms per branch. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_stores_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `stock_movements`.store_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_stores_name` | `btree (branch_id, name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_stores_name` | `UNIQUE (branch_id, name)` |

---

## student_documents

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `student_documents` |
| Purpose | Student documents (B-Form copy, certificates, report cards). visible_to_parent/published_* replace the former student_documents_access table (view kept). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `document_type` | varchar(50) | NOT NULL |  |  |
| `file_name` | varchar(255) | NOT NULL |  |  |
| `file_path` | text | NOT NULL |  |  |
| `uploaded_by` | uuid | NULL |  |  |
| `verified_by` | uuid | NULL |  |  |
| `verified_at` | timestamptz | NULL |  |  |
| `verification_status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `visible_to_parent` | boolean | NOT NULL | `false` |  |
| `published_by` | uuid | NULL |  |  |
| `published_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_student_documents_published_by` | published_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_student_documents_student` | student_id | `students`(id) | 1:N (one-to-many) | CASCADE |
| `fk_student_documents_uploaded_by` | uploaded_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_student_documents_verified_by` | verified_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_student_documents_parent_visible` | `btree (student_id) WHERE visible_to_parent` |
| `ix_student_documents_student` | `btree (student_id, document_type)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_student_documents_published` | `CHECK (((NOT visible_to_parent) OR (published_at IS NOT NULL)))` |
| `ck_student_documents_verification` | `CHECK (((verification_status)::text = ANY ((ARRAY['pending'::character varying, 'verified'::character varying, 'rejected'::character varying, 'not_required'::character varying])::text[])))` |

**Triggers**: `trg_student_documents_updated_at` → `set_updated_at()`

---

## student_fees

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `student_fees` |
| Purpose | Which fee structure applies to which enrollment and when. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `enrollment_id` | uuid | NOT NULL |  |  |
| `fee_structure_id` | uuid | NOT NULL |  |  |
| `assigned_date` | date | NOT NULL | `CURRENT_DATE` |  |
| `effective_from` | date | NOT NULL |  |  |
| `effective_to` | date | NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_student_fees_enrollment` | enrollment_id, student_id | `enrollments`(id, student_id) | 1:N (one-to-many) | RESTRICT |
| `fk_student_fees_structure` | fee_structure_id | `fee_structures`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_student_fees_student` | student_id | `students`(id) | 1:N (one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_student_fees_structure` | `btree (fee_structure_id)` |
| `ix_student_fees_student` | `btree (student_id)` |
| `uq_student_fees` | `btree (enrollment_id, fee_structure_id, effective_from)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_student_fees_dates` | `CHECK (((effective_to IS NULL) OR (effective_to >= effective_from)))` |
| `uq_student_fees` | `UNIQUE (enrollment_id, fee_structure_id, effective_from)` |

---

## student_profiles

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `student_profiles` |
| Purpose | Extended student data (1:1). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `address` | text | NOT NULL |  |  |
| `province` | varchar(50) | NULL |  |  |
| `district` | varchar(80) | NULL |  |  |
| `city` | varchar(80) | NULL |  |  |
| `postal_code` | varchar(10) | NULL |  |  |
| `emergency_contact` | varchar(20) | NOT NULL |  |  |
| `medical_notes` | text | NULL |  | PRIVATE medical data: requires students.medical.view; consider application-level encryption. |
| `allergies` | text | NULL |  |  |
| `additional_information` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_student_profiles_student` | student_id | `students`(id) | 1:1 (one-to-zero-or-one) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_student_profiles_student` | `btree (student_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_student_profiles_student` | `UNIQUE (student_id)` |

**Triggers**: `trg_student_profiles_updated_at` → `set_updated_at()`

---

## student_status_history

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `student_status_history` |
| Purpose | Every change of students.status (written automatically by trigger). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `old_status` | varchar(20) | NULL |  |  |
| `new_status` | varchar(20) | NOT NULL |  |  |
| `effective_date` | date | NOT NULL |  |  |
| `reason` | text | NULL |  |  |
| `changed_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_student_status_history_changed_by` | changed_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_student_status_history_student` | student_id | `students`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_student_status_history_student` | `btree (student_id, effective_date DESC)` |

---

## student_transport

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `student_transport` |
| Purpose | Student transport subscriptions over time. Stops must belong to the route (composite FKs). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `route_id` | uuid | NOT NULL |  |  |
| `pickup_stop_id` | uuid | NOT NULL |  |  |
| `dropoff_stop_id` | uuid | NOT NULL |  |  |
| `vehicle_id` | uuid | NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_student_transport_dropoff` | dropoff_stop_id, route_id | `route_stops`(id, route_id) | 1:N (one-to-many) | RESTRICT |
| `fk_student_transport_pickup` | pickup_stop_id, route_id | `route_stops`(id, route_id) | 1:N (one-to-many) | RESTRICT |
| `fk_student_transport_route` | route_id | `routes`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_student_transport_student` | student_id | `students`(id) | 1:N (one-to-many) — at most one child where (end_date IS NULL) | CASCADE |
| `fk_student_transport_vehicle` | vehicle_id | `vehicles`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_student_transport_route` | `btree (route_id)` |
| `ix_student_transport_vehicle` | `btree (vehicle_id)` |
| `uq_student_transport_open` | `btree (student_id) WHERE (end_date IS NULL)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_student_transport_dates` | `CHECK (((end_date IS NULL) OR (end_date >= start_date)))` |

---

## students

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `students` |
| Purpose | Student master record (lifecycle: admission -> graduation). Class/section membership lives in enrollments. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `admission_no` | varchar(30) | NOT NULL |  |  |
| `registration_no` | varchar(30) | NULL |  |  |
| `first_name` | varchar(80) | NOT NULL |  |  |
| `middle_name` | varchar(80) | NULL |  |  |
| `last_name` | varchar(80) | NULL |  | Nullable (changed from spec): many students have single-part names. |
| `full_name` | varchar(250) | NULL | GENERATED: `(((first_name) \|\| COALESCE((' ' \|\| (middle_name)), '')) \|\| COALESCE((' ' \|\| (last_name)), ''))` | Generated from first/middle/last name - never written directly (removes update anomaly). |
| `date_of_birth` | date | NOT NULL |  |  |
| `gender` | varchar(10) | NOT NULL |  |  |
| `blood_group` | varchar(3) | NULL |  |  |
| `religion` | varchar(30) | NULL |  |  |
| `nationality` | varchar(50) | NOT NULL | `'Pakistani'::character varying` |  |
| `b_form_number` | varchar(15) | NULL |  | NADRA B-Form (13 digits). PRIVATE: only roles with students.bform.view; exclude from student_list. |
| `photo` | text | NULL |  |  |
| `admission_date` | date | NOT NULL |  |  |
| `previous_school` | varchar(200) | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'active'::character varying` |  |
| `created_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |
| `deleted_at` | timestamptz | NULL |  |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_students_created_by` | created_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `admissions`.student_id, `attendance`.student_id, `book_loans`.student_id, `conversations`.student_id, `discounts`.student_id, `enrollments`.student_id, `exam_registrations`.student_id, `guardians`.student_id, `invoices`.student_id, `leave_requests`.student_id, `marks`.student_id, `payments`.student_id, `promotions`.student_id, `report_cards`.student_id, `student_documents`.student_id, `student_fees`.student_id, `student_profiles`.student_id, `student_status_history`.student_id, `student_transport`.student_id, `submissions`.student_id, `transfers`.student_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_students_full_name` | `btree (lower((full_name)::text))` |
| `ix_students_status` | `btree (status) WHERE (deleted_at IS NULL)` |
| `uq_students_admission_no` | `btree (admission_no)` (unique) |
| `uq_students_bform` | `btree (b_form_number) WHERE ((b_form_number IS NOT NULL) AND (deleted_at IS NULL))` (unique) |
| `uq_students_registration_no` | `btree (registration_no) WHERE (registration_no IS NOT NULL)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_students_bform` | `CHECK (((b_form_number IS NULL) OR ((b_form_number)::text ~ '^[0-9]{5}-?[0-9]{7}-?[0-9]$'::text)))` |
| `ck_students_blood_group` | `CHECK (((blood_group IS NULL) OR ((blood_group)::text = ANY ((ARRAY['A+'::character varying, 'A-'::character varying, 'B+'::character varying, 'B-'::character varying, 'AB+'::character varying, 'AB-'::character varying, 'O+'::character varying, 'O-'::character varying])::text[]))))` |
| `ck_students_dates` | `CHECK ((admission_date >= date_of_birth))` |
| `ck_students_gender` | `CHECK (((gender)::text = ANY ((ARRAY['male'::character varying, 'female'::character varying, 'other'::character varying])::text[])))` |
| `ck_students_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'withdrawn'::character varying, 'graduated'::character varying, 'transferred'::character varying])::text[])))` |
| `uq_students_admission_no` | `UNIQUE (admission_no)` |

**Triggers**: `trg_students_status_history` → `log_student_status_change()`, `trg_students_updated_at` → `set_updated_at()`

---

## subjects

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `subjects` |
| Purpose | Subject catalogue of the school. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(100) | NOT NULL |  |  |
| `subject_code` | varchar(20) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `subject_type` | varchar(20) | NOT NULL | `'theory'::character varying` |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `class_subjects`.subject_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_subjects_code` | `btree (subject_code)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_subjects_type` | `CHECK (((subject_type)::text = ANY ((ARRAY['theory'::character varying, 'practical'::character varying, 'theory_practical'::character varying, 'activity'::character varying, 'optional'::character varying])::text[])))` |
| `uq_subjects_code` | `UNIQUE (subject_code)` |

**Triggers**: `trg_subjects_updated_at` → `set_updated_at()`

---

## submission_files

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `submission_files` |
| Purpose | Files uploaded with a submission (1:N). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `submission_id` | uuid | NOT NULL |  |  |
| `file_name` | varchar(255) | NOT NULL |  |  |
| `file_path` | text | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_submission_files_submission` | submission_id | `submissions`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_submission_files_submission` | `btree (submission_id)` |

---

## submissions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `submissions` |
| Purpose | A student's submission for an assignment (one per student). |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `assignments` and `students` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `assignment_id` | uuid | NOT NULL |  |  |
| `student_id` | uuid | NOT NULL |  |  |
| `submitted_by` | uuid | NULL |  | NEW. Parent or teacher user who uploaded on the student's behalf. |
| `submitted_at` | timestamptz | NULL |  |  |
| `submission_text` | text | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_submissions_assignment` | assignment_id | `assignments`(id) | 1:N (one-to-many) | CASCADE |
| `fk_submissions_student` | student_id | `students`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_submissions_submitted_by` | submitted_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Referenced by:** `grades`.submission_id, `submission_files`.submission_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_submissions_student` | `btree (student_id)` |
| `uq_submissions` | `btree (assignment_id, student_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_submissions_status` | `CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'submitted'::character varying, 'late'::character varying, 'graded'::character varying, 'returned'::character varying, 'missing'::character varying])::text[])))` |
| `ck_submissions_submitted` | `CHECK ((((status)::text = ANY ((ARRAY['pending'::character varying, 'missing'::character varying])::text[])) OR (submitted_at IS NOT NULL)))` |
| `uq_submissions` | `UNIQUE (assignment_id, student_id)` |

**Triggers**: `trg_submissions_updated_at` → `set_updated_at()`

---

## substitutions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `substitutions` |
| Purpose | One-day replacement of a teacher for a period. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `timetable_slot_id` | uuid | NOT NULL |  |  |
| `original_teacher_id` | uuid | NOT NULL |  |  |
| `substitute_teacher_id` | uuid | NOT NULL |  |  |
| `substitution_date` | date | NOT NULL |  |  |
| `staff_task_id` | uuid | NULL |  |  |
| `reason` | text | NOT NULL |  |  |
| `assigned_by` | uuid | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_substitutions_assigned_by` | assigned_by | `users`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_substitutions_original` | original_teacher_id | `employees`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_substitutions_period` | timetable_slot_id | `timetable_slots`(id) | 1:N (one-to-many) | CASCADE |
| `fk_substitutions_substitute` | substitute_teacher_id | `employees`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_substitutions_task` | staff_task_id | `staff_tasks`(id) | 0..1:N (optional one-to-many) | SET NULL |

**Indexes**

| Name | Definition |
|---|---|
| `ix_substitutions_substitute` | `btree (substitute_teacher_id, substitution_date)` |
| `ix_substitutions_task` | `btree (staff_task_id) WHERE (staff_task_id IS NOT NULL)` |
| `uq_substitutions` | `btree (timetable_slot_id, substitution_date)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_substitutions_distinct` | `CHECK ((original_teacher_id <> substitute_teacher_id))` |
| `uq_substitutions` | `UNIQUE (timetable_slot_id, substitution_date)` |

---

## suppliers

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `suppliers` |
| Purpose | Vendors. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(150) | NOT NULL |  |  |
| `phone` | varchar(20) | NULL |  |  |
| `email` | varchar(255) | NULL |  |  |
| `address` | text | NULL |  |  |
| `ntn_number` | varchar(20) | NULL |  | NEW. FBR National Tax Number (optional). |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Referenced by:** `purchase_orders`.supplier_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_suppliers_name` | `btree (name)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_suppliers_name` | `UNIQUE (name)` |

**Triggers**: `trg_suppliers_updated_at` → `set_updated_at()`

---

## syllabus

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `syllabus` |
| Purpose | Syllabus units for a class-subject. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `class_subject_id` | uuid | NOT NULL |  |  |
| `title` | varchar(200) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `sequence` | smallint | NOT NULL | `1` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_syllabus_class_subject` | class_subject_id | `class_subjects`(id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `topics`.syllabus_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_syllabus_sequence` | `btree (class_subject_id, sequence)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_syllabus_sequence` | `UNIQUE (class_subject_id, sequence)` |

**Triggers**: `trg_syllabus_updated_at` → `set_updated_at()`

---

## teacher_subjects

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `teacher_subjects` |
| Purpose | Which teacher teaches which class-subject in which section. Section/class and session consistency enforced by trigger. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `class_subjects` and `employees` and `sections` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `teacher_id` | uuid | NOT NULL |  |  |
| `class_subject_id` | uuid | NOT NULL |  |  |
| `section_id` | uuid | NOT NULL |  |  |
| `session_id` | uuid | NOT NULL |  |  |
| `assigned_by` | uuid | NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NULL |  |  |
| `is_active` | boolean | NOT NULL | `true` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_teacher_subjects_assigned_by` | assigned_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_teacher_subjects_class_subject` | class_subject_id | `class_subjects`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_teacher_subjects_section` | section_id | `sections`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_teacher_subjects_session` | session_id | `sessions`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_teacher_subjects_teacher` | teacher_id | `employees`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `homework`.teacher_subject_id, `lesson_plans`.teacher_subject_id, `timetable_slots`.teacher_subject_id, class_subject_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_teacher_subjects_class_subject` | `btree (class_subject_id)` |
| `ix_teacher_subjects_section` | `btree (section_id, class_subject_id)` |
| `ix_teacher_subjects_teacher` | `btree (teacher_id, session_id)` |
| `uq_teacher_subjects` | `btree (teacher_id, class_subject_id, section_id, start_date)` (unique) |
| `uq_teacher_subjects_id_cs` | `btree (id, class_subject_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_teacher_subjects_dates` | `CHECK (((end_date IS NULL) OR (end_date >= start_date)))` |
| `uq_teacher_subjects` | `UNIQUE (teacher_id, class_subject_id, section_id, start_date)` |
| `uq_teacher_subjects_id_cs` | `UNIQUE (id, class_subject_id)` |

**Triggers**: `trg_teacher_subjects_check` → `check_teacher_assignment()`, `trg_teacher_subjects_updated_at` → `set_updated_at()`

---

## teachers

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `teachers` |
| Purpose | Teaching-specific profile; 1:0..1 with employees. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `employee_id` | uuid | NOT NULL |  |  |
| `qualification` | varchar(150) | NOT NULL |  |  |
| `specialization` | varchar(150) | NULL |  |  |
| `experience_years` | smallint | NOT NULL | `0` |  |
| `certification` | text | NULL |  |  |
| `bio` | text | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_teachers_employee` | employee_id | `employees`(id) | 1:1 (one-to-zero-or-one) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_teachers_employee` | `btree (employee_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_teachers_experience` | `CHECK (((experience_years >= 0) AND (experience_years <= 70)))` |
| `uq_teachers_employee` | `UNIQUE (employee_id)` |

**Triggers**: `trg_teachers_updated_at` → `set_updated_at()`

---

## terms

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `terms` |
| Purpose | Terms within a session (First Term, Mid Term ...). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `session_id` | uuid | NOT NULL |  |  |
| `name` | varchar(50) | NOT NULL |  |  |
| `start_date` | date | NOT NULL |  |  |
| `end_date` | date | NOT NULL |  |  |
| `sequence` | smallint | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_terms_session` | session_id | `sessions`(id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `exams`.term_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_terms_name` | `btree (session_id, name)` (unique) |
| `uq_terms_sequence` | `btree (session_id, sequence)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_terms_dates` | `CHECK ((end_date > start_date))` |
| `ck_terms_sequence` | `CHECK ((sequence > 0))` |
| `uq_terms_name` | `UNIQUE (session_id, name)` |
| `uq_terms_sequence` | `UNIQUE (session_id, sequence)` |

---

## timetable_history

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `timetable_history` |
| Purpose | History of timetable slot changes. timetable_id added so deleted slots keep their history. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `timetable_slot_id` | uuid | NULL |  |  |
| `timetable_id` | uuid | NOT NULL |  |  |
| `change_type` | varchar(10) | NOT NULL |  |  |
| `old_values` | jsonb | NULL |  |  |
| `new_values` | jsonb | NULL |  |  |
| `changed_by` | uuid | NULL |  |  |
| `changed_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_timetable_history_changed_by` | changed_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_timetable_history_period` | timetable_slot_id | `timetable_slots`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_timetable_history_timetable` | timetable_id | `timetables`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_timetable_history_period` | `btree (timetable_slot_id) WHERE (timetable_slot_id IS NOT NULL)` |
| `ix_timetable_history_timetable` | `btree (timetable_id, changed_at DESC)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_timetable_history_type` | `CHECK (((change_type)::text = ANY ((ARRAY['insert'::character varying, 'update'::character varying, 'delete'::character varying])::text[])))` |

---

## timetable_slots

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `timetable_slots` |
| Purpose | Slots of a timetable. Teacher/classroom/section overlap is rejected by trg_timetable_slots_conflict. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `timetable_id` | uuid | NOT NULL |  |  |
| `class_subject_id` | uuid | NULL |  |  |
| `teacher_subject_id` | uuid | NULL |  |  |
| `room_id` | uuid | NULL |  |  |
| `period_type` | varchar(10) | NOT NULL | `'lesson'::character varying` | NEW. Breaks/assemblies have no subject or teacher. |
| `day_of_week` | smallint | NOT NULL |  | ISO day: 1 = Monday ... 7 = Sunday. |
| `start_time` | time | NOT NULL |  |  |
| `end_time` | time | NOT NULL |  |  |
| `period_number` | smallint | NOT NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_timetable_slots_assignment` | teacher_subject_id, class_subject_id | `teacher_subjects`(id, class_subject_id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_timetable_slots_class_subject` | class_subject_id | `class_subjects`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_timetable_slots_classroom` | room_id | `rooms`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_timetable_slots_timetable` | timetable_id | `timetables`(id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `substitutions`.timetable_slot_id, `timetable_history`.timetable_slot_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_timetable_slots_assignment` | `btree (teacher_subject_id, day_of_week)` |
| `ix_timetable_slots_classroom` | `btree (room_id, day_of_week)` |
| `uq_timetable_slots` | `btree (timetable_id, day_of_week, period_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_timetable_slots_day` | `CHECK (((day_of_week >= 1) AND (day_of_week <= 7)))` |
| `ck_timetable_slots_lesson` | `CHECK ((((period_type)::text <> 'lesson'::text) OR ((class_subject_id IS NOT NULL) AND (teacher_subject_id IS NOT NULL))))` |
| `ck_timetable_slots_number` | `CHECK ((period_number > 0))` |
| `ck_timetable_slots_time` | `CHECK ((end_time > start_time))` |
| `ck_timetable_slots_type` | `CHECK (((period_type)::text = ANY ((ARRAY['lesson'::character varying, 'break'::character varying, 'assembly'::character varying, 'activity'::character varying, 'free'::character varying])::text[])))` |
| `uq_timetable_slots` | `UNIQUE (timetable_id, day_of_week, period_number)` |

**Triggers**: `trg_timetable_slots_conflict` → `check_timetable_conflict()`, `trg_timetable_slots_log` → `log_timetable_change()`, `trg_timetable_slots_updated_at` → `set_updated_at()`

---

## timetables

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `timetables` |
| Purpose | Versioned weekly timetable of a section (effective date range). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `session_id` | uuid | NOT NULL |  |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `class_id` | uuid | NOT NULL |  |  |
| `section_id` | uuid | NOT NULL |  |  |
| `effective_from` | date | NOT NULL |  |  |
| `effective_to` | date | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'draft'::character varying` |  |
| `created_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_timetables_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_timetables_class` | class_id, branch_id | `classes`(id, branch_id) | 1:N (one-to-many) | RESTRICT |
| `fk_timetables_created_by` | created_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_timetables_section` | section_id, class_id | `sections`(id, class_id) | 1:N (one-to-many) | RESTRICT |
| `fk_timetables_session` | session_id | `sessions`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `timetable_history`.timetable_id, `timetable_slots`.timetable_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_timetables` | `btree (section_id, effective_from)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_timetables_dates` | `CHECK (((effective_to IS NULL) OR (effective_to >= effective_from)))` |
| `ck_timetables_status` | `CHECK (((status)::text = ANY ((ARRAY['draft'::character varying, 'active'::character varying, 'archived'::character varying])::text[])))` |
| `uq_timetables` | `UNIQUE (section_id, effective_from)` |

**Triggers**: `trg_timetables_updated_at` → `set_updated_at()`

---

## topics

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `topics` |
| Purpose | Topic tree of a syllabus (self-referencing for sub-topics). |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `syllabus_id` | uuid | NOT NULL |  |  |
| `parent_topic_id` | uuid | NULL |  |  |
| `topic_name` | varchar(200) | NOT NULL |  |  |
| `description` | text | NULL |  |  |
| `sequence` | smallint | NOT NULL | `1` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_topics_parent` | parent_topic_id | `topics`(id) | 0..1:N (optional one-to-many) | CASCADE |
| `fk_topics_syllabus` | syllabus_id | `syllabus`(id) | 1:N (one-to-many) | CASCADE |

**Referenced by:** `lesson_plans`.topic_id, `topics`.parent_topic_id

**Indexes**

| Name | Definition |
|---|---|
| `ix_topics_parent` | `btree (parent_topic_id)` |
| `ix_topics_syllabus` | `btree (syllabus_id, sequence)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_topics_not_self` | `CHECK (((parent_topic_id IS NULL) OR (parent_topic_id <> id)))` |

---

## transactions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `transactions` |
| Purpose | Cash-book style index of every money movement, linked to its journal entry. UNIQUE(source) prevents double posting. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `transaction_number` | varchar(30) | NOT NULL |  |  |
| `transaction_type` | varchar(20) | NOT NULL |  |  |
| `source_type` | varchar(40) | NOT NULL |  |  |
| `source_id` | uuid | NOT NULL |  |  |
| `amount` | numeric(14,2) | NOT NULL |  |  |
| `transaction_date` | date | NOT NULL |  |  |
| `journal_entry_id` | uuid | NULL |  | Nullable (changed): recorded first, linked when the journal entry is posted. |
| `status` | varchar(20) | NOT NULL | `'recorded'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_transactions_journal` | journal_entry_id | `journal_entries`(id) | 0..1:N (optional one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_transactions_date` | `btree (transaction_date, transaction_type)` |
| `ix_transactions_journal` | `btree (journal_entry_id)` |
| `uq_transactions_number` | `btree (transaction_number)` (unique) |
| `uq_transactions_source` | `btree (source_type, source_id, transaction_type)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_transactions_amount` | `CHECK ((amount > (0)::numeric))` |
| `ck_transactions_status` | `CHECK (((status)::text = ANY ((ARRAY['recorded'::character varying, 'posted'::character varying, 'reversed'::character varying])::text[])))` |
| `ck_transactions_type` | `CHECK (((transaction_type)::text = ANY ((ARRAY['fee_collection'::character varying, 'fee_refund'::character varying, 'expense'::character varying, 'payroll'::character varying, 'adjustment'::character varying, 'other_income'::character varying, 'transfer'::character varying])::text[])))` |
| `uq_transactions_number` | `UNIQUE (transaction_number)` |
| `uq_transactions_source` | `UNIQUE (source_type, source_id, transaction_type)` |

---

## transfers

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `transfers` |
| Purpose | Branch-to-branch (internal) or leaving-to-another-school (external) transfers. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `student_id` | uuid | NOT NULL |  |  |
| `transfer_type` | varchar(20) | NOT NULL | `'internal'::character varying` |  |
| `from_branch_id` | uuid | NOT NULL |  |  |
| `to_branch_id` | uuid | NULL |  |  |
| `from_enrollment_id` | uuid | NOT NULL |  |  |
| `to_enrollment_id` | uuid | NULL |  |  |
| `destination_school` | varchar(200) | NULL |  |  |
| `transfer_date` | date | NOT NULL |  |  |
| `reason` | text | NOT NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'requested'::character varying` |  |
| `approved_by` | uuid | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_transfers_approved_by` | approved_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_transfers_from_branch` | from_branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_transfers_from_enrollment` | from_enrollment_id, student_id | `enrollments`(id, student_id) | 1:N (one-to-many) | RESTRICT |
| `fk_transfers_student` | student_id | `students`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_transfers_to_branch` | to_branch_id | `branches`(id) | 0..1:N (optional one-to-many) | RESTRICT |
| `fk_transfers_to_enrollment` | to_enrollment_id, student_id | `enrollments`(id, student_id) | 0..1:N (optional one-to-many) | RESTRICT |

**Indexes**

| Name | Definition |
|---|---|
| `ix_transfers_from_enrollment` | `btree (from_enrollment_id)` |
| `ix_transfers_student` | `btree (student_id)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_transfers_approval` | `CHECK ((((status)::text <> ALL ((ARRAY['approved'::character varying, 'completed'::character varying])::text[])) OR (approved_by IS NOT NULL)))` |
| `ck_transfers_status` | `CHECK (((status)::text = ANY ((ARRAY['requested'::character varying, 'approved'::character varying, 'rejected'::character varying, 'completed'::character varying, 'cancelled'::character varying])::text[])))` |
| `ck_transfers_target` | `CHECK (((((transfer_type)::text = 'internal'::text) AND (to_branch_id IS NOT NULL)) OR (((transfer_type)::text = 'external'::text) AND (to_branch_id IS NULL) AND (to_enrollment_id IS NULL))))` |
| `ck_transfers_type` | `CHECK (((transfer_type)::text = ANY ((ARRAY['internal'::character varying, 'external'::character varying])::text[])))` |

**Triggers**: `trg_transfers_updated_at` → `set_updated_at()`

---

## user_branches

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `user_branches` |
| Purpose | Branches a user may work in; one default branch per user. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `branches` and `users` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `access_level` | varchar(10) | NOT NULL | `'full'::character varying` |  |
| `is_default` | boolean | NOT NULL | `false` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_user_branches_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | CASCADE |
| `fk_user_branches_user` | user_id | `users`(id) | 1:N (one-to-many) — at most one child where is_default | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_user_branches_branch` | `btree (branch_id)` |
| `uq_user_branches` | `btree (user_id, branch_id)` (unique) |
| `uq_user_branches_default` | `btree (user_id) WHERE is_default` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_user_branches_level` | `CHECK (((access_level)::text = ANY ((ARRAY['read'::character varying, 'write'::character varying, 'full'::character varying])::text[])))` |
| `uq_user_branches` | `UNIQUE (user_id, branch_id)` |

---

## user_permissions

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `user_permissions` |
| Purpose | Per-user grant (is_allowed=true) or deny (false) on top of roles. Deny wins. Optional branch scope and expiry. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `branches` and `permissions` and `users` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `permission_id` | uuid | NOT NULL |  |  |
| `is_allowed` | boolean | NOT NULL |  |  |
| `branch_id` | uuid | NULL |  |  |
| `reason` | text | NULL |  |  |
| `granted_by` | uuid | NULL |  |  |
| `expires_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_user_permissions_branch` | branch_id | `branches`(id) | 0..1:N (optional one-to-many) | CASCADE |
| `fk_user_permissions_granted_by` | granted_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_user_permissions_permission` | permission_id | `permissions`(id) | 1:N (one-to-many) | CASCADE |
| `fk_user_permissions_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_user_permissions` | `btree (user_id, permission_id, branch_id) NULLS NOT DISTINCT` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `uq_user_permissions` | `UNIQUE NULLS NOT DISTINCT (user_id, permission_id, branch_id)` |

---

## user_preferences

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `user_preferences` |
| Purpose | Per-user, per-app UI preferences. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `app_type` | varchar(10) | NOT NULL |  |  |
| `language` | varchar(10) | NOT NULL | `'en'::character varying` |  |
| `theme` | varchar(10) | NOT NULL | `'system'::character varying` |  |
| `notification_settings` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `preferences` | jsonb | NOT NULL | `'{}'::jsonb` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_user_preferences_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `uq_user_preferences` | `btree (user_id, app_type)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_user_preferences_app` | `CHECK (((app_type)::text = ANY ((ARRAY['admin'::character varying, 'teacher'::character varying, 'parent'::character varying])::text[])))` |
| `ck_user_preferences_theme` | `CHECK (((theme)::text = ANY ((ARRAY['light'::character varying, 'dark'::character varying, 'system'::character varying])::text[])))` |
| `uq_user_preferences` | `UNIQUE (user_id, app_type)` |

**Triggers**: `trg_user_preferences_updated_at` → `set_updated_at()`

---

## user_roles

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `user_roles` |
| Purpose | Roles held by a user (M:N), optionally scoped to a branch and time window. branch_id NULL = all branches. |
| Primary Key | `id` |
| Relationship role | Junction table resolving M:N between `branches` and `roles` and `users` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `user_id` | uuid | NOT NULL |  |  |
| `role_id` | uuid | NOT NULL |  |  |
| `branch_id` | uuid | NULL |  |  |
| `assigned_by` | uuid | NULL |  |  |
| `valid_from` | timestamptz | NOT NULL | `now()` |  |
| `valid_until` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_user_roles_assigned_by` | assigned_by | `users`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_user_roles_branch` | branch_id | `branches`(id) | 0..1:N (optional one-to-many) | CASCADE |
| `fk_user_roles_role` | role_id | `roles`(id) | 1:N (one-to-many) | RESTRICT |
| `fk_user_roles_user` | user_id | `users`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_user_roles_branch` | `btree (branch_id)` |
| `ix_user_roles_role` | `btree (role_id)` |
| `uq_user_roles` | `btree (user_id, role_id, branch_id) NULLS NOT DISTINCT` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_user_roles_validity` | `CHECK (((valid_until IS NULL) OR (valid_until > valid_from)))` |
| `uq_user_roles` | `UNIQUE NULLS NOT DISTINCT (user_id, role_id, branch_id)` |

---

## users

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `users` |
| Purpose | Every login identity of this school: staff, teachers and parents. Students do not log in. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `name` | varchar(150) | NOT NULL |  |  |
| `email` | varchar(255) | NULL |  |  |
| `phone` | varchar(20) | NOT NULL |  | Normalised digits (E.164 recommended, e.g. +923001234567). Unique among non-deleted users; primary login for parents. |
| `username` | varchar(50) | NULL |  |  |
| `password_hash` | varchar(255) | NULL |  | Argon2id/bcrypt hash from the application. NULL only while status = pending (invited, OTP login not yet completed). |
| `profile_photo` | text | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'pending'::character varying` |  |
| `two_factor_enabled` | boolean | NOT NULL | `false` |  |
| `failed_login_count` | smallint | NOT NULL | `0` |  |
| `locked_until` | timestamptz | NULL |  |  |
| `email_verified_at` | timestamptz | NULL |  |  |
| `phone_verified_at` | timestamptz | NULL |  |  |
| `last_login_at` | timestamptz | NULL |  |  |
| `password_changed_at` | timestamptz | NULL |  |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |
| `deleted_at` | timestamptz | NULL |  |  |

**Referenced by:** `accounting_periods`.closed_by, `admissions`.reviewed_by, `announcement_recipients`.user_id, `announcements`.created_by, `app_features`.updated_by, `app_settings`.updated_by, `appraisals`.reviewer_id, `asset_assignments`.assigned_by, `attendance_corrections`.approved_by, `attendance_corrections`.requested_by, `attendance_sheets`.marked_by, `attendance`.marked_by, `audit_logs`.user_id, `book_loans`.issued_by, `book_returns`.returned_by, `branding`.updated_by, `calendar_events`.created_by, `consents`.user_id, `conversation_members`.user_id, `conversations`.created_by, `delegated_actions`.performed_by, `delegated_actions`.performed_for, `delivery_logs`.user_id, `devices`.user_id, `discounts`.approved_by, `employee_documents`.uploaded_by, `employee_documents`.verified_by, `employees`.user_id, `enrollments`.created_by, `exams`.created_by, `expenses`.approved_by, `expenses`.recorded_by, `exports`.requested_by, `files`.uploaded_by, `grades`.graded_by, `guardians`.approved_by, `homework_files`.uploaded_by, `homework`.created_by, `integrations`.configured_by, `invoice_adjustments`.approved_by, `invoices`.generated_by, `journal_entries`.created_by, `journal_entries`.posted_by, `leave_requests`.reviewed_by, `leaves`.approved_by, `lesson_plans`.created_by, `login_sessions`.user_id, `marks`.approved_by, `marks`.entered_by, `messages`.sender_id, `notification_preferences`.user_id, `notifications`.user_id, `otp_codes`.user_id, `parents`.user_id, `payments`.collected_by, `payroll_runs`.approved_by, `payroll_runs`.generated_by, `payslip_adjustments`.created_by, `period_attendance`.marked_by, `promotions`.promoted_by, `published_results`.published_by, `purchase_orders`.approved_by, `purchase_orders`.created_by, `refunds`.approved_by, `report_cards`.generated_by, `roles`.created_by, `salaries`.changed_by, `salary_payments`.paid_by, `settings`.updated_by, `staff_attendance`.marked_by, `staff_tasks`.assigned_by_user_id, `staff_tasks`.assigned_to_user_id, `stock_movements`.created_by, `student_documents`.published_by, `student_documents`.uploaded_by, `student_documents`.verified_by, `student_status_history`.changed_by, `students`.created_by, `submissions`.submitted_by, `substitutions`.assigned_by, `teacher_subjects`.assigned_by, `timetable_history`.changed_by, `timetables`.created_by, `transfers`.approved_by, `user_branches`.user_id, `user_permissions`.granted_by, `user_permissions`.user_id, `user_preferences`.user_id, `user_roles`.assigned_by, `user_roles`.user_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_users_email` | `btree (email) WHERE ((email IS NOT NULL) AND (deleted_at IS NULL))` (unique) |
| `uq_users_phone` | `btree (phone) WHERE (deleted_at IS NULL)` (unique) |
| `uq_users_username` | `btree (username) WHERE ((username IS NOT NULL) AND (deleted_at IS NULL))` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_users_email_lower` | `CHECK (((email IS NULL) OR ((email)::text = lower((email)::text))))` |
| `ck_users_failed_login` | `CHECK ((failed_login_count >= 0))` |
| `ck_users_password` | `CHECK (((password_hash IS NOT NULL) OR ((status)::text = 'pending'::text)))` |
| `ck_users_phone` | `CHECK (((phone)::text ~ '^\+?[0-9]{7,15}$'::text))` |
| `ck_users_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'inactive'::character varying, 'suspended'::character varying, 'pending'::character varying])::text[])))` |
| `ck_users_username_lower` | `CHECK (((username IS NULL) OR ((username)::text = lower((username)::text))))` |

**Triggers**: `trg_users_updated_at` → `set_updated_at()`

---

## vehicle_maintenance

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `vehicle_maintenance` |
| Purpose | Service/repair history per vehicle. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `vehicle_id` | uuid | NOT NULL |  |  |
| `maintenance_date` | date | NOT NULL |  |  |
| `description` | text | NOT NULL |  |  |
| `amount` | numeric(12,2) | NOT NULL | `0` |  |
| `status` | varchar(20) | NOT NULL | `'scheduled'::character varying` |  |
| `expense_id` | uuid | NULL |  | NEW. Links the cost to the accounting expense. |
| `created_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_vehicle_maintenance_expense` | expense_id | `expenses`(id) | 0..1:N (optional one-to-many) | SET NULL |
| `fk_vehicle_maintenance_vehicle` | vehicle_id | `vehicles`(id) | 1:N (one-to-many) | CASCADE |

**Indexes**

| Name | Definition |
|---|---|
| `ix_vehicle_maintenance_vehicle` | `btree (vehicle_id, maintenance_date DESC)` |

**Constraints**

| Name | Definition |
|---|---|
| `ck_vehicle_maintenance_amount` | `CHECK ((amount >= (0)::numeric))` |
| `ck_vehicle_maintenance_status` | `CHECK (((status)::text = ANY ((ARRAY['scheduled'::character varying, 'in_progress'::character varying, 'completed'::character varying, 'cancelled'::character varying])::text[])))` |

---

## vehicles

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `vehicles` |
| Purpose | School transport fleet per branch. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `branch_id` | uuid | NOT NULL |  |  |
| `registration_number` | varchar(20) | NOT NULL |  |  |
| `vehicle_type` | varchar(20) | NOT NULL |  |  |
| `capacity` | smallint | NOT NULL |  |  |
| `model` | varchar(100) | NULL |  |  |
| `status` | varchar(20) | NOT NULL | `'active'::character varying` |  |
| `created_at` | timestamptz | NOT NULL | `now()` |  |
| `updated_at` | timestamptz | NOT NULL | `now()` |  |

**Foreign keys**

| Constraint | Columns | References | Cardinality | On delete |
|---|---|---|---|---|
| `fk_vehicles_branch` | branch_id | `branches`(id) | 1:N (one-to-many) | RESTRICT |

**Referenced by:** `gps_logs`.vehicle_id, `student_transport`.vehicle_id, `vehicle_maintenance`.vehicle_id

**Indexes**

| Name | Definition |
|---|---|
| `uq_vehicles_registration` | `btree (registration_number)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_vehicles_capacity` | `CHECK ((capacity > 0))` |
| `ck_vehicles_status` | `CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'maintenance'::character varying, 'inactive'::character varying, 'retired'::character varying])::text[])))` |
| `ck_vehicles_type` | `CHECK (((vehicle_type)::text = ANY ((ARRAY['bus'::character varying, 'coaster'::character varying, 'van'::character varying, 'car'::character varying, 'other'::character varying])::text[])))` |
| `uq_vehicles_registration` | `UNIQUE (registration_number)` |

**Triggers**: `trg_vehicles_updated_at` → `set_updated_at()`

---

## webhooks

| Property | Description |
|---|---|
| Database | Tenant |
| Table Name | `webhooks` |
| Purpose | Inbound callbacks for this school (payment gateways, SMS DLRs). UNIQUE(provider,event_id) = idempotency. |
| Primary Key | `id` |

**Fields**

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | uuid | NOT NULL | `gen_random_uuid()` |  |
| `provider` | varchar(50) | NOT NULL |  |  |
| `event_id` | varchar(150) | NOT NULL |  |  |
| `event_type` | varchar(100) | NOT NULL |  |  |
| `payload` | jsonb | NOT NULL |  |  |
| `signature_valid` | boolean | NULL |  |  |
| `processing_status` | varchar(20) | NOT NULL | `'received'::character varying` |  |
| `error_message` | text | NULL |  |  |
| `received_at` | timestamptz | NOT NULL | `now()` |  |
| `processed_at` | timestamptz | NULL |  |  |

**Indexes**

| Name | Definition |
|---|---|
| `ix_webhooks_pending` | `btree (processing_status, received_at) WHERE ((processing_status)::text = ANY ((ARRAY['received'::character varying, 'failed'::character varying])::text[]))` |
| `uq_webhooks` | `btree (provider, event_id)` (unique) |

**Constraints**

| Name | Definition |
|---|---|
| `ck_webhooks_status` | `CHECK (((processing_status)::text = ANY ((ARRAY['received'::character varying, 'processing'::character varying, 'processed'::character varying, 'failed'::character varying, 'ignored'::character varying])::text[])))` |
| `uq_webhooks` | `UNIQUE (provider, event_id)` |

---

## Views

| View | Purpose |
|---|---|
| `attendance_settings` | Compatibility view for spec table 10.6 (merged into settings, category = attendance). |
| `billable_counts` | Students and teachers this school is billed for: active, not deleted students; employees with a teacher profile who are active or on leave. |
| `current_enrollments` | Current class/section of each active student. |
| `current_salaries` | Replaces employees.basic_salary (removed to avoid three copies of salary). |
| `employee_salary_history` | Compatibility view for spec table 8.9 (merged into salaries). |
| `parent_app_settings` | Compatibility view for spec table 17.1. |
| `stock_levels` | Current stock per item and location, derived from the stock ledger. |
| `student_documents_access` | Compatibility view for spec table 17.4 (merged into student_documents). |
| `student_list` | Non-sensitive student listing (no B-Form, no medical data) for broad read roles. |
| `teacher_app_settings` | Compatibility view for spec table 17.2. |

## Functions

| Function | Purpose |
|---|---|
| `app_current_user_id()` | users.id of the acting user, from the app.current_user_id transaction setting (NULL if unset). |
| `check_assignment_grade()` |  |
| `check_fee_refund_total()` |  |
| `check_grading_band_overlap()` |  |
| `check_journal_entry()` |  |
| `check_message_sender()` |  |
| `check_salary_overlap()` |  |
| `check_student_marks()` |  |
| `check_teacher_assignment()` |  |
| `check_timetable_conflict()` |  |
| `log_student_status_change()` |  |
| `log_timetable_change()` |  |
| `on_fee_payment_status_change()` |  |
| `on_payment_allocation_change()` |  |
| `prevent_modification()` |  |
| `protect_fee_payment()` |  |
| `protect_journal_lines()` |  |
| `recalc_invoice_paid()` | Derives invoices.paid_amount/status from allocations of confirmed payments. |
| `recalc_invoice_subtotal()` |  |
| `recalc_purchase_order_total()` |  |
| `set_updated_at()` |  |
