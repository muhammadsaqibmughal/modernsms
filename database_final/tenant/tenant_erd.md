# Tenant (school schema) - ER diagrams

The tables created in every school's schema: **145 tables, 303 foreign keys**, in 21 modules. There is no `school_id` column: each school has its own schema.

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
* **When you change the schema**, edit `tenant_schema.sql` first (it is the source of truth), then update the matching entity
  and lines here and in `tenant_schema.dbml` so all three stay in sync.

* **Who-did-it columns are left out of the lines** to keep the diagrams readable: 70 foreign keys such as `created_by`, `approved_by` or `marked_by` that point to `users`. They are still marked **FK** with `ref users` on the column itself.
* Each module diagram shows its own tables in full. Tables from other modules that they reference are shown with their key only.

## Contents

1. [Overview of modules](#overview-of-modules)
2. [Schema versioning](#schema-versioning)
3. [Users](#users)
4. [School profile branding settings branches](#school-profile-branding-settings-branches)
5. [Roles permissions access](#roles-permissions-access)
6. [Employees](#employees)
7. [Academics](#academics)
8. [Students and parents](#students-and-parents)
9. [Staff task delegation](#staff-task-delegation)
10. [Attendance](#attendance)
11. [Timetable](#timetable)
12. [Homework and assignments](#homework-and-assignments)
13. [Examinations and results](#examinations-and-results)
14. [Fees](#fees)
15. [Accounting](#accounting)
16. [Hr and payroll](#hr-and-payroll)
17. [Communication and notifications](#communication-and-notifications)
18. [Parent teacher app support](#parent-teacher-app-support)
19. [Library](#library)
20. [Transport](#transport)
21. [Inventory and procurement](#inventory-and-procurement)
22. [Audit integrations privacy](#audit-integrations-privacy)

## Overview of modules

Arrows point from a module to the module it references; the number is how many foreign keys (who-did-it columns not counted).

```mermaid
flowchart LR
    schema_versioning["Schema versioning<br/>1 tables"]
    users["Users<br/>2 tables"]
    school_profile_branding_settings_branches["School profile branding settings branches<br/>7 tables"]
    roles_permissions_access["Roles permissions access<br/>9 tables"]
    employees["Employees<br/>8 tables"]
    academics["Academics<br/>12 tables"]
    students_and_parents["Students and parents<br/>10 tables"]
    staff_task_delegation["Staff task delegation<br/>2 tables"]
    attendance["Attendance<br/>5 tables"]
    timetable["Timetable<br/>5 tables"]
    homework_and_assignments["Homework and assignments<br/>6 tables"]
    examinations_and_results["Examinations and results<br/>10 tables"]
    fees["Fees<br/>14 tables"]
    accounting["Accounting<br/>7 tables"]
    hr_and_payroll["Hr and payroll<br/>9 tables"]
    communication_and_notifications["Communication and notifications<br/>9 tables"]
    parent_teacher_app_support["Parent teacher app support<br/>2 tables"]
    library["Library<br/>5 tables"]
    transport["Transport<br/>7 tables"]
    inventory_and_procurement["Inventory and procurement<br/>9 tables"]
    audit_integrations_privacy["Audit integrations privacy<br/>6 tables"]
    academics -->|2| employees
    academics -->|3| school_profile_branding_settings_branches
    accounting -->|2| school_profile_branding_settings_branches
    attendance -->|5| academics
    attendance -->|1| school_profile_branding_settings_branches
    attendance -->|2| students_and_parents
    audit_integrations_privacy -->|2| users
    communication_and_notifications -->|1| academics
    communication_and_notifications -->|1| school_profile_branding_settings_branches
    communication_and_notifications -->|1| students_and_parents
    communication_and_notifications -->|6| users
    employees -->|2| school_profile_branding_settings_branches
    employees -->|2| users
    examinations_and_results -->|9| academics
    examinations_and_results -->|1| employees
    examinations_and_results -->|6| students_and_parents
    examinations_and_results -->|1| timetable
    fees -->|2| academics
    fees -->|1| accounting
    fees -->|2| school_profile_branding_settings_branches
    fees -->|7| students_and_parents
    homework_and_assignments -->|1| academics
    homework_and_assignments -->|1| students_and_parents
    hr_and_payroll -->|5| employees
    hr_and_payroll -->|1| school_profile_branding_settings_branches
    inventory_and_procurement -->|1| employees
    inventory_and_procurement -->|3| school_profile_branding_settings_branches
    library -->|1| employees
    library -->|1| school_profile_branding_settings_branches
    library -->|1| students_and_parents
    parent_teacher_app_support -->|3| students_and_parents
    parent_teacher_app_support -->|1| users
    roles_permissions_access -->|3| school_profile_branding_settings_branches
    roles_permissions_access -->|6| users
    school_profile_branding_settings_branches -->|1| employees
    school_profile_branding_settings_branches -->|1| users
    staff_task_delegation -->|2| academics
    staff_task_delegation -->|1| employees
    staff_task_delegation -->|2| users
    students_and_parents -->|5| academics
    students_and_parents -->|4| school_profile_branding_settings_branches
    students_and_parents -->|1| users
    timetable -->|5| academics
    timetable -->|2| employees
    timetable -->|2| school_profile_branding_settings_branches
    timetable -->|1| staff_task_delegation
    transport -->|1| accounting
    transport -->|1| employees
    transport -->|2| school_profile_branding_settings_branches
    transport -->|1| students_and_parents
```

## schema-versioning

**Schema versioning** - `migrations`.

```mermaid
erDiagram
    migrations {
        varchar version PK
        varchar description
        varchar checksum "nullable"
        timestamptz applied_at
    }
```

## users

**Users** - `users`, `files`.

```mermaid
erDiagram
    users {
        uuid id PK
        varchar name
        varchar email "nullable"
        varchar phone
        varchar username "nullable"
        varchar password_hash "nullable"
        text profile_photo "nullable"
        varchar status
        boolean two_factor_enabled
        smallint failed_login_count
        timestamptz locked_until "nullable"
        timestamptz email_verified_at "nullable"
        timestamptz phone_verified_at "nullable"
        timestamptz last_login_at "nullable"
        timestamptz password_changed_at "nullable"
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    files {
        uuid id PK
        uuid uploaded_by FK "ref users"
        varchar entity_type
        uuid entity_id "nullable"
        varchar original_name
        text storage_path
        varchar mime_type
        bigint file_size
        varchar checksum "nullable"
        varchar visibility
        timestamptz created_at
        timestamptz deleted_at "nullable"
    }
```

## school-profile-branding-settings-branches

**School profile branding settings branches** - `school`, `branding`, `app_settings`, `settings`, `app_features`, `branches`, `departments`.
Referenced from other modules (key only): `employees`, `files`.

```mermaid
erDiagram
    school {
        uuid id PK
        boolean singleton UK
        varchar school_name
        varchar short_name "nullable"
        varchar registration_number "nullable"
        varchar school_code UK
        varchar email
        varchar phone
        varchar alternate_phone "nullable"
        varchar website "nullable"
        text address
        varchar province
        varchar district
        varchar city
        varchar postal_code "nullable"
        varchar country
        varchar timezone
        char currency
        uuid logo_file_id FK "ref files"
        date established_date "nullable"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    branding {
        uuid id PK
        boolean singleton UK
        varchar school_name_display
        text logo_light "nullable"
        text logo_dark "nullable"
        text favicon "nullable"
        varchar primary_color
        varchar secondary_color "nullable"
        varchar accent_color "nullable"
        varchar background_color "nullable"
        varchar text_color "nullable"
        varchar font_family "nullable"
        varchar theme_mode
        text login_background "nullable"
        text dashboard_banner "nullable"
        text custom_css "nullable"
        uuid updated_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    app_settings {
        uuid id PK
        varchar app_type UK
        varchar app_display_name
        text app_logo "nullable"
        text splash_screen_image "nullable"
        text welcome_message "nullable"
        varchar primary_color "nullable"
        varchar secondary_color "nullable"
        varchar support_email "nullable"
        varchar support_phone "nullable"
        boolean enable_push_notifications
        boolean enable_in_app_messaging
        jsonb configuration
        uuid updated_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    settings {
        uuid id PK
        varchar setting_key UK
        jsonb setting_value
        varchar category
        text description "nullable"
        uuid updated_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    app_features {
        uuid id PK
        varchar app_type
        varchar feature_key
        boolean is_enabled
        jsonb configuration
        uuid updated_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    branches {
        uuid id PK
        varchar branch_name
        varchar branch_code UK
        text address
        varchar city
        varchar phone "nullable"
        varchar email "nullable"
        uuid branch_head_id FK "ref employees"
        boolean is_main
        varchar status
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    departments {
        uuid id PK
        uuid branch_id FK "ref branches"
        varchar name
        varchar code
        text description "nullable"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    employees {
        uuid id PK
    }
    files {
        uuid id PK
    }
    employees |o--o{ branches : "branch_head_id"
    branches |o--o{ departments : "branch_id"
    files |o--o{ school : "logo_file_id"
```

## roles-permissions-access

**Roles permissions access** - `roles`, `permissions`, `role_permissions`, `user_roles`, `user_permissions`, `user_branches`, `devices`, `login_sessions`, `otp_codes`.
Referenced from other modules (key only): `users`, `branches`.

```mermaid
erDiagram
    roles {
        uuid id PK
        varchar name
        varchar slug UK
        text description "nullable"
        boolean is_system_role
        boolean is_editable
        boolean is_active
        uuid created_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    permissions {
        uuid id PK
        varchar module
        varchar submodule "nullable"
        varchar permission_key UK
        varchar permission_name
        text description "nullable"
        boolean is_sensitive
        timestamptz created_at
    }
    role_permissions {
        uuid id PK
        uuid role_id FK "ref roles"
        uuid permission_id FK "ref permissions"
        boolean allowed
        timestamptz created_at
    }
    user_roles {
        uuid id PK
        uuid user_id FK "ref users"
        uuid role_id FK "ref roles"
        uuid branch_id FK "ref branches"
        uuid assigned_by FK "ref users"
        timestamptz valid_from
        timestamptz valid_until "nullable"
        timestamptz created_at
    }
    user_permissions {
        uuid id PK
        uuid user_id FK "ref users"
        uuid permission_id FK "ref permissions"
        boolean is_allowed
        uuid branch_id FK "ref branches"
        text reason "nullable"
        uuid granted_by FK "ref users"
        timestamptz expires_at "nullable"
        timestamptz created_at
    }
    user_branches {
        uuid id PK
        uuid user_id FK "ref users"
        uuid branch_id FK "ref branches"
        varchar access_level
        boolean is_default
        timestamptz created_at
    }
    devices {
        uuid id PK
        uuid user_id FK "ref users"
        varchar device_identifier
        varchar device_name "nullable"
        varchar device_type
        varchar app_type "nullable"
        text push_token "nullable"
        timestamptz last_active_at "nullable"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    login_sessions {
        uuid id PK
        uuid user_id FK "ref users"
        varchar session_token_hash UK
        uuid device_id FK "ref devices"
        inet ip_address "nullable"
        text user_agent "nullable"
        timestamptz created_at
        timestamptz last_seen_at "nullable"
        timestamptz expires_at
        timestamptz revoked_at "nullable"
    }
    otp_codes {
        uuid id PK
        uuid user_id FK "ref users"
        varchar purpose
        varchar channel
        varchar token_hash UK
        smallint attempts
        timestamptz expires_at
        timestamptz consumed_at "nullable"
        timestamptz created_at
    }
    users {
        uuid id PK
    }
    branches {
        uuid id PK
    }
    users ||--o{ devices : "user_id"
    devices |o--o{ login_sessions : "device_id"
    users ||--o{ login_sessions : "user_id"
    users ||--o{ otp_codes : "user_id"
    permissions ||--o{ role_permissions : "permission_id"
    roles ||--o{ role_permissions : "role_id"
    branches ||--o{ user_branches : "branch_id"
    users ||--o{ user_branches : "user_id"
    branches |o--o{ user_permissions : "branch_id"
    permissions ||--o{ user_permissions : "permission_id"
    users ||--o{ user_permissions : "user_id"
    branches |o--o{ user_roles : "branch_id"
    roles ||--o{ user_roles : "role_id"
    users ||--o{ user_roles : "user_id"
```

## employees

**Employees** - `employees`, `teachers`, `employee_documents`, `leave_types`, `leaves`, `staff_attendance`, `appraisals`, `emergency_contacts`.
Referenced from other modules (key only): `users`, `branches`, `departments`.

```mermaid
erDiagram
    employees {
        uuid id PK
        uuid user_id FK, UK "ref users"
        varchar employee_no UK
        uuid branch_id FK "ref branches"
        uuid department_id FK "ref departments"
        varchar designation
        varchar employment_type
        date joining_date
        date confirmation_date "nullable"
        date leaving_date "nullable"
        varchar employment_status
        uuid reporting_manager_id FK "ref employees"
        varchar cnic_number "nullable"
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    teachers {
        uuid id PK
        uuid employee_id FK, UK "ref employees"
        varchar qualification
        varchar specialization "nullable"
        smallint experience_years
        text certification "nullable"
        text bio "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    employee_documents {
        uuid id PK
        uuid employee_id FK "ref employees"
        varchar document_type
        varchar file_name "nullable"
        text file_path
        uuid uploaded_by FK "ref users"
        uuid verified_by FK "ref users"
        timestamptz verified_at "nullable"
        timestamptz created_at
    }
    leave_types {
        uuid id PK
        varchar name UK
        numeric annual_allowance
        boolean is_paid
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    leaves {
        uuid id PK
        uuid employee_id FK "ref employees"
        uuid leave_type_id FK "ref leave_types"
        date start_date
        date end_date
        numeric total_days
        text reason
        varchar status
        uuid approved_by FK "ref users"
        timestamptz decided_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    staff_attendance {
        uuid id PK
        uuid employee_id FK "ref employees"
        date attendance_date
        timestamptz check_in "nullable"
        timestamptz check_out "nullable"
        varchar status
        text remarks "nullable"
        uuid marked_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    appraisals {
        uuid id PK
        uuid employee_id FK "ref employees"
        uuid reviewer_id FK "ref users"
        varchar review_period
        numeric rating
        text comments "nullable"
        date review_date
        timestamptz created_at
    }
    emergency_contacts {
        uuid id PK
        uuid employee_id FK "ref employees"
        varchar contact_name
        varchar relationship
        varchar phone
        text address "nullable"
        boolean is_primary
        timestamptz created_at
    }
    users {
        uuid id PK
    }
    branches {
        uuid id PK
    }
    departments {
        uuid id PK
    }
    employees ||--o{ appraisals : "employee_id"
    users ||--o{ appraisals : "reviewer_id"
    employees ||--o{ emergency_contacts : "employee_id"
    employees ||--o{ employee_documents : "employee_id"
    branches ||--o{ employees : "branch_id"
    departments |o--o{ employees : "department_id"
    employees |o--o{ employees : "reporting_manager_id"
    users |o--o| employees : "user_id"
    employees ||--o{ leaves : "employee_id"
    leave_types ||--o{ leaves : "leave_type_id"
    employees ||--o{ staff_attendance : "employee_id"
    employees ||--o| teachers : "employee_id"
```

## academics

**Academics** - `sessions`, `terms`, `classes`, `sections`, `subjects`, `class_subjects`, `teacher_subjects`, `calendar_events`, `holidays`, `syllabus`, `topics`, `lesson_plans`.
Referenced from other modules (key only): `branches`, `employees`.

```mermaid
erDiagram
    sessions {
        uuid id PK
        varchar name UK
        date start_date
        date end_date
        boolean is_current
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    terms {
        uuid id PK
        uuid session_id FK "ref sessions"
        varchar name
        date start_date
        date end_date
        smallint sequence
        timestamptz created_at
    }
    classes {
        uuid id PK
        uuid branch_id FK "ref branches"
        varchar name
        smallint grade_level
        text description "nullable"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    sections {
        uuid id PK
        uuid class_id FK "ref classes"
        varchar name
        smallint capacity
        uuid class_teacher_id FK "ref employees"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    subjects {
        uuid id PK
        varchar name
        varchar subject_code UK
        text description "nullable"
        varchar subject_type
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    class_subjects {
        uuid id PK
        uuid class_id FK "ref classes"
        uuid subject_id FK "ref subjects"
        uuid session_id FK "ref sessions"
        boolean is_compulsory
        numeric maximum_marks
        numeric passing_marks
        timestamptz created_at
        timestamptz updated_at
    }
    teacher_subjects {
        uuid id PK
        uuid teacher_id FK "ref employees"
        uuid class_subject_id FK "ref class_subjects"
        uuid section_id FK "ref sections"
        uuid session_id FK "ref sessions"
        uuid assigned_by FK "ref users"
        date start_date
        date end_date "nullable"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    calendar_events {
        uuid id PK
        uuid session_id FK "ref sessions"
        uuid branch_id FK "ref branches"
        varchar title
        varchar event_type
        date start_date
        date end_date
        text description "nullable"
        uuid created_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    holidays {
        uuid id PK
        uuid branch_id FK "ref branches"
        varchar name
        date start_date
        date end_date
        text description "nullable"
        timestamptz created_at
    }
    syllabus {
        uuid id PK
        uuid class_subject_id FK "ref class_subjects"
        varchar title
        text description "nullable"
        smallint sequence
        timestamptz created_at
        timestamptz updated_at
    }
    topics {
        uuid id PK
        uuid syllabus_id FK "ref syllabus"
        uuid parent_topic_id FK "ref topics"
        varchar topic_name
        text description "nullable"
        smallint sequence
        timestamptz created_at
    }
    lesson_plans {
        uuid id PK
        uuid teacher_subject_id FK "ref teacher_subjects"
        uuid topic_id FK "ref topics"
        varchar lesson_title
        date lesson_date
        text objectives "nullable"
        text activities "nullable"
        varchar status
        uuid created_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    branches {
        uuid id PK
    }
    employees {
        uuid id PK
    }
    branches |o--o{ calendar_events : "branch_id"
    sessions ||--o{ calendar_events : "session_id"
    classes ||--o{ class_subjects : "class_id"
    sessions ||--o{ class_subjects : "session_id"
    subjects ||--o{ class_subjects : "subject_id"
    branches ||--o{ classes : "branch_id"
    branches |o--o{ holidays : "branch_id"
    teacher_subjects ||--o{ lesson_plans : "teacher_subject_id"
    topics |o--o{ lesson_plans : "topic_id"
    classes ||--o{ sections : "class_id"
    employees |o--o{ sections : "class_teacher_id"
    class_subjects ||--o{ syllabus : "class_subject_id"
    class_subjects ||--o{ teacher_subjects : "class_subject_id"
    sections ||--o{ teacher_subjects : "section_id"
    sessions ||--o{ teacher_subjects : "session_id"
    employees ||--o{ teacher_subjects : "teacher_id"
    sessions ||--o{ terms : "session_id"
    topics |o--o{ topics : "parent_topic_id"
    syllabus ||--o{ topics : "syllabus_id"
```

## students-and-parents

**Students and parents** - `students`, `student_profiles`, `parents`, `guardians`, `admissions`, `enrollments`, `promotions`, `transfers`, `student_status_history`, `student_documents`.
Referenced from other modules (key only): `branches`, `classes`, `sessions`, `sections`, `users`.

```mermaid
erDiagram
    students {
        uuid id PK
        varchar admission_no UK
        varchar registration_no "nullable"
        varchar first_name
        varchar middle_name "nullable"
        varchar last_name "nullable"
        varchar full_name "nullable"
        date date_of_birth
        varchar gender
        varchar blood_group "nullable"
        varchar religion "nullable"
        varchar nationality
        varchar b_form_number "nullable"
        text photo "nullable"
        date admission_date
        varchar previous_school "nullable"
        varchar status
        uuid created_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    student_profiles {
        uuid id PK
        uuid student_id FK, UK "ref students"
        text address
        varchar province "nullable"
        varchar district "nullable"
        varchar city "nullable"
        varchar postal_code "nullable"
        varchar emergency_contact
        text medical_notes "nullable"
        text allergies "nullable"
        jsonb additional_information
        timestamptz created_at
        timestamptz updated_at
    }
    parents {
        uuid id PK
        uuid user_id FK, UK "ref users"
        varchar occupation "nullable"
        varchar workplace "nullable"
        varchar cnic_number "nullable"
        text address "nullable"
        varchar preferred_language
        jsonb notification_preference
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "nullable"
    }
    guardians {
        uuid id PK
        uuid student_id FK "ref students"
        uuid parent_id FK "ref parents"
        varchar relationship
        boolean is_primary
        boolean is_emergency_contact
        boolean can_view_results
        boolean can_view_fees
        boolean can_pay_fees
        boolean can_receive_notifications
        varchar access_status
        uuid approved_by FK "ref users"
        timestamptz approved_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    admissions {
        uuid id PK
        varchar application_number UK
        uuid session_id FK "ref sessions"
        varchar student_name
        date date_of_birth
        varchar gender
        varchar guardian_name
        varchar guardian_phone
        varchar guardian_email "nullable"
        uuid requested_class_id FK "ref classes"
        uuid branch_id FK "ref branches, classes"
        date application_date
        varchar status
        uuid student_id FK "ref students"
        uuid reviewed_by FK "ref users"
        timestamptz reviewed_at "nullable"
        text remarks "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    enrollments {
        uuid id PK
        uuid student_id FK "ref students"
        uuid session_id FK "ref sessions"
        uuid branch_id FK "ref branches, classes"
        uuid class_id FK "ref classes, sections"
        uuid section_id FK "ref sections"
        varchar roll_number "nullable"
        varchar admission_type
        date enrollment_date
        date end_date "nullable"
        varchar status
        boolean is_current
        uuid created_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    promotions {
        uuid id PK
        uuid student_id FK "ref enrollments, students"
        uuid old_enrollment_id FK, UK "ref enrollments"
        uuid new_enrollment_id FK, UK "ref enrollments"
        varchar promotion_type
        date promotion_date
        uuid promoted_by FK "ref users"
        text remarks "nullable"
        timestamptz created_at
    }
    transfers {
        uuid id PK
        uuid student_id FK "ref enrollments, students"
        varchar transfer_type
        uuid from_branch_id FK "ref branches"
        uuid to_branch_id FK "ref branches"
        uuid from_enrollment_id FK "ref enrollments"
        uuid to_enrollment_id FK "ref enrollments"
        varchar destination_school "nullable"
        date transfer_date
        text reason
        varchar status
        uuid approved_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    student_status_history {
        uuid id PK
        uuid student_id FK "ref students"
        varchar old_status "nullable"
        varchar new_status
        date effective_date
        text reason "nullable"
        uuid changed_by FK "ref users"
        timestamptz created_at
    }
    student_documents {
        uuid id PK
        uuid student_id FK "ref students"
        varchar document_type
        varchar file_name
        text file_path
        uuid uploaded_by FK "ref users"
        uuid verified_by FK "ref users"
        timestamptz verified_at "nullable"
        varchar verification_status
        boolean visible_to_parent
        uuid published_by FK "ref users"
        timestamptz published_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    branches {
        uuid id PK
    }
    classes {
        uuid id PK
        uuid branch_id FK "ref branches"
    }
    sessions {
        uuid id PK
    }
    sections {
        uuid id PK
        uuid class_id FK "ref classes"
    }
    users {
        uuid id PK
    }
    branches ||--o{ admissions : "branch_id"
    classes ||--o{ admissions : "requested_class_id, branch_id"
    sessions |o--o{ admissions : "session_id"
    students |o--o{ admissions : "student_id"
    branches ||--o{ enrollments : "branch_id"
    classes ||--o{ enrollments : "class_id, branch_id"
    sections ||--o{ enrollments : "section_id, class_id"
    sessions ||--o{ enrollments : "session_id"
    students ||--o{ enrollments : "student_id"
    parents ||--o{ guardians : "parent_id"
    students ||--o{ guardians : "student_id"
    users ||--o| parents : "user_id"
    enrollments ||--o{ promotions : "new_enrollment_id, student_id"
    enrollments ||--o{ promotions : "old_enrollment_id, student_id"
    students ||--o{ promotions : "student_id"
    students ||--o{ student_documents : "student_id"
    students ||--o| student_profiles : "student_id"
    students ||--o{ student_status_history : "student_id"
    branches ||--o{ transfers : "from_branch_id"
    enrollments ||--o{ transfers : "from_enrollment_id, student_id"
    students ||--o{ transfers : "student_id"
    branches |o--o{ transfers : "to_branch_id"
    enrollments |o--o{ transfers : "to_enrollment_id, student_id"
```

## staff-task-delegation

**Staff task delegation** - `staff_tasks`, `delegated_actions`.
Referenced from other modules (key only): `users`, `classes`, `sections`, `employees`.

```mermaid
erDiagram
    staff_tasks {
        uuid id PK
        varchar task_type
        uuid assigned_to_user_id FK "ref users"
        uuid assigned_by_user_id FK "ref users"
        uuid related_teacher_id FK "ref employees"
        uuid related_class_id FK "ref classes"
        uuid related_section_id FK "ref sections"
        date related_date "nullable"
        text reason
        varchar status
        timestamptz start_at "nullable"
        timestamptz end_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    delegated_actions {
        uuid id PK
        uuid staff_task_id FK "ref staff_tasks"
        uuid performed_by FK "ref users"
        uuid performed_for FK "ref users"
        varchar task_type
        varchar module
        varchar entity_type
        uuid entity_id
        varchar action
        text reason "nullable"
        jsonb metadata
        timestamptz created_at
    }
    users {
        uuid id PK
    }
    classes {
        uuid id PK
    }
    sections {
        uuid id PK
    }
    employees {
        uuid id PK
    }
    staff_tasks |o--o{ delegated_actions : "staff_task_id"
    users ||--o{ staff_tasks : "assigned_by_user_id"
    users ||--o{ staff_tasks : "assigned_to_user_id"
    classes |o--o{ staff_tasks : "related_class_id"
    sections |o--o{ staff_tasks : "related_section_id"
    employees |o--o{ staff_tasks : "related_teacher_id"
```

## attendance

**Attendance** - `attendance_sheets`, `attendance`, `attendance_periods`, `period_attendance`, `attendance_corrections`.
Referenced from other modules (key only): `enrollments`, `students`, `classes`, `sections`, `branches`, `sessions`.

```mermaid
erDiagram
    attendance_sheets {
        uuid id PK
        uuid branch_id FK "ref branches, classes"
        uuid class_id FK "ref classes, sections"
        uuid section_id FK "ref sections"
        uuid session_id FK "ref sessions"
        date attendance_date
        uuid marked_by FK "ref users"
        timestamptz submitted_at "nullable"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    attendance {
        uuid id PK
        uuid attendance_sheet_id FK "ref attendance_sheets"
        date attendance_date FK "ref attendance_sheets"
        uuid student_id FK "ref enrollments, students"
        uuid enrollment_id FK "ref enrollments"
        varchar status
        time arrival_time "nullable"
        text remarks "nullable"
        uuid marked_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    attendance_periods {
        uuid id PK
        uuid class_id FK "ref classes, sections"
        uuid section_id FK "ref sections"
        varchar period_name
        smallint sequence
        timestamptz created_at
    }
    period_attendance {
        uuid id PK
        uuid attendance_id FK "ref attendance"
        uuid attendance_period_id FK "ref attendance_periods"
        varchar status
        uuid marked_by FK "ref users"
        timestamptz created_at
    }
    attendance_corrections {
        uuid id PK
        uuid attendance_id FK "ref attendance"
        uuid requested_by FK "ref users"
        varchar old_status
        varchar requested_status
        text reason
        uuid approved_by FK "ref users"
        timestamptz decided_at "nullable"
        varchar status
        timestamptz created_at
    }
    enrollments {
        uuid id PK
        uuid student_id FK "ref students"
    }
    students {
        uuid id PK
    }
    classes {
        uuid id PK
        uuid branch_id FK "ref branches"
    }
    sections {
        uuid id PK
        uuid class_id FK "ref classes"
    }
    branches {
        uuid id PK
    }
    sessions {
        uuid id PK
    }
    enrollments ||--o{ attendance : "enrollment_id, student_id"
    attendance_sheets ||--o{ attendance : "attendance_sheet_id, attendance_date"
    students ||--o{ attendance : "student_id"
    attendance ||--o{ attendance_corrections : "attendance_id"
    classes ||--o{ attendance_periods : "class_id"
    sections ||--o{ attendance_periods : "section_id, class_id"
    branches ||--o{ attendance_sheets : "branch_id"
    classes ||--o{ attendance_sheets : "class_id, branch_id"
    sections ||--o{ attendance_sheets : "section_id, class_id"
    sessions ||--o{ attendance_sheets : "session_id"
    attendance ||--o{ period_attendance : "attendance_id"
    attendance_periods ||--o{ period_attendance : "attendance_period_id"
```

## timetable

**Timetable** - `rooms`, `timetables`, `timetable_slots`, `substitutions`, `timetable_history`.
Referenced from other modules (key only): `branches`, `employees`, `staff_tasks`, `teacher_subjects`, `class_subjects`, `classes`, `sections`, `sessions`.

```mermaid
erDiagram
    rooms {
        uuid id PK
        uuid branch_id FK "ref branches"
        varchar room_name
        varchar room_type
        smallint capacity
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    timetables {
        uuid id PK
        uuid session_id FK "ref sessions"
        uuid branch_id FK "ref branches, classes"
        uuid class_id FK "ref classes, sections"
        uuid section_id FK "ref sections"
        date effective_from
        date effective_to "nullable"
        varchar status
        uuid created_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    timetable_slots {
        uuid id PK
        uuid timetable_id FK "ref timetables"
        uuid class_subject_id FK "ref class_subjects, teacher_subjects"
        uuid teacher_subject_id FK "ref teacher_subjects"
        uuid room_id FK "ref rooms"
        varchar period_type
        smallint day_of_week
        time start_time
        time end_time
        smallint period_number
        timestamptz created_at
        timestamptz updated_at
    }
    substitutions {
        uuid id PK
        uuid timetable_slot_id FK "ref timetable_slots"
        uuid original_teacher_id FK "ref employees"
        uuid substitute_teacher_id FK "ref employees"
        date substitution_date
        uuid staff_task_id FK "ref staff_tasks"
        text reason
        uuid assigned_by FK "ref users"
        timestamptz created_at
    }
    timetable_history {
        uuid id PK
        uuid timetable_slot_id FK "ref timetable_slots"
        uuid timetable_id FK "ref timetables"
        varchar change_type
        jsonb old_values "nullable"
        jsonb new_values "nullable"
        uuid changed_by FK "ref users"
        timestamptz changed_at
    }
    branches {
        uuid id PK
    }
    employees {
        uuid id PK
    }
    staff_tasks {
        uuid id PK
    }
    teacher_subjects {
        uuid id PK
        uuid class_subject_id FK "ref class_subjects"
    }
    class_subjects {
        uuid id PK
    }
    classes {
        uuid id PK
        uuid branch_id FK "ref branches"
    }
    sections {
        uuid id PK
        uuid class_id FK "ref classes"
    }
    sessions {
        uuid id PK
    }
    branches ||--o{ rooms : "branch_id"
    employees ||--o{ substitutions : "original_teacher_id"
    timetable_slots ||--o{ substitutions : "timetable_slot_id"
    employees ||--o{ substitutions : "substitute_teacher_id"
    staff_tasks |o--o{ substitutions : "staff_task_id"
    timetable_slots |o--o{ timetable_history : "timetable_slot_id"
    timetables ||--o{ timetable_history : "timetable_id"
    teacher_subjects |o--o{ timetable_slots : "teacher_subject_id, class_subject_id"
    class_subjects |o--o{ timetable_slots : "class_subject_id"
    rooms |o--o{ timetable_slots : "room_id"
    timetables ||--o{ timetable_slots : "timetable_id"
    branches ||--o{ timetables : "branch_id"
    classes ||--o{ timetables : "class_id, branch_id"
    sections ||--o{ timetables : "section_id, class_id"
    sessions ||--o{ timetables : "session_id"
```

## homework-and-assignments

**Homework and assignments** - `homework`, `homework_files`, `assignments`, `submissions`, `submission_files`, `grades`.
Referenced from other modules (key only): `teacher_subjects`, `students`.

```mermaid
erDiagram
    homework {
        uuid id PK
        uuid teacher_subject_id FK "ref teacher_subjects"
        varchar title
        text description
        date assigned_date
        date due_date
        varchar status
        uuid created_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    homework_files {
        uuid id PK
        uuid homework_id FK "ref homework"
        varchar file_name
        text file_path
        uuid uploaded_by FK "ref users"
        timestamptz created_at
    }
    assignments {
        uuid id PK
        uuid homework_id FK "ref homework"
        numeric total_marks
        varchar submission_type
        boolean allow_late_submission
        text instructions "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    submissions {
        uuid id PK
        uuid assignment_id FK "ref assignments"
        uuid student_id FK "ref students"
        uuid submitted_by FK "ref users"
        timestamptz submitted_at "nullable"
        text submission_text "nullable"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    submission_files {
        uuid id PK
        uuid submission_id FK "ref submissions"
        varchar file_name
        text file_path
        timestamptz created_at
    }
    grades {
        uuid id PK
        uuid submission_id FK, UK "ref submissions"
        numeric marks_obtained
        text feedback "nullable"
        uuid graded_by FK "ref users"
        timestamptz graded_at
    }
    teacher_subjects {
        uuid id PK
    }
    students {
        uuid id PK
    }
    homework ||--o{ assignments : "homework_id"
    submissions ||--o| grades : "submission_id"
    teacher_subjects ||--o{ homework : "teacher_subject_id"
    homework ||--o{ homework_files : "homework_id"
    submissions ||--o{ submission_files : "submission_id"
    assignments ||--o{ submissions : "assignment_id"
    students ||--o{ submissions : "student_id"
```

## examinations-and-results

**Examinations and results** - `grading_scales`, `grade_bands`, `exams`, `exam_classes`, `exam_papers`, `exam_schedules`, `exam_registrations`, `marks`, `report_cards`, `published_results`.
Referenced from other modules (key only): `classes`, `sections`, `class_subjects`, `enrollments`, `students`, `employees`, `rooms`, `sessions`, `terms`.

```mermaid
erDiagram
    grading_scales {
        uuid id PK
        varchar name
        text description "nullable"
        uuid session_id FK "ref sessions"
        boolean is_default
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    grade_bands {
        uuid id PK
        uuid grading_scale_id FK "ref grading_scales"
        numeric minimum_percentage
        numeric maximum_percentage
        varchar grade
        numeric grade_point "nullable"
        varchar remarks "nullable"
    }
    exams {
        uuid id PK
        uuid session_id FK "ref sessions"
        uuid term_id FK "ref terms"
        uuid grading_scale_id FK "ref grading_scales"
        varchar name
        varchar exam_type
        date start_date
        date end_date
        varchar status
        uuid created_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    exam_classes {
        uuid id PK
        uuid exam_id FK "ref exams"
        uuid class_id FK "ref classes, sections"
        uuid section_id FK "ref sections"
        timestamptz created_at
    }
    exam_papers {
        uuid id PK
        uuid exam_id FK "ref exams"
        uuid class_subject_id FK "ref class_subjects"
        numeric total_marks
        numeric passing_marks
        numeric theory_marks
        numeric practical_marks
        timestamptz created_at
        timestamptz updated_at
    }
    exam_schedules {
        uuid id PK
        uuid exam_paper_id FK "ref exam_papers"
        uuid section_id FK "ref sections"
        date exam_date
        time start_time
        time end_time
        uuid room_id FK "ref rooms"
        uuid invigilator_id FK "ref employees"
        timestamptz created_at
    }
    exam_registrations {
        uuid id PK
        uuid exam_id FK "ref exams"
        uuid student_id FK "ref enrollments, students"
        uuid enrollment_id FK "ref enrollments"
        varchar roll_number "nullable"
        varchar status
        timestamptz created_at
    }
    marks {
        uuid id PK
        uuid exam_paper_id FK "ref exam_papers"
        uuid student_id FK "ref enrollments, students"
        uuid enrollment_id FK "ref enrollments"
        varchar attendance_status
        numeric theory_obtained "nullable"
        numeric practical_obtained "nullable"
        text remarks "nullable"
        uuid entered_by FK "ref users"
        uuid approved_by FK "ref users"
        timestamptz approved_at "nullable"
        varchar approval_status
        timestamptz created_at
        timestamptz updated_at
    }
    report_cards {
        uuid id PK
        uuid exam_id FK "ref exams"
        uuid student_id FK "ref enrollments, students"
        uuid enrollment_id FK "ref enrollments"
        numeric total_marks
        numeric obtained_marks
        numeric percentage
        varchar grade "nullable"
        integer position "nullable"
        jsonb attendance_summary
        text remarks "nullable"
        text file_path "nullable"
        timestamptz generated_at
        uuid generated_by FK "ref users"
        timestamptz published_at "nullable"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    published_results {
        uuid id PK
        uuid exam_id FK "ref exams"
        uuid class_id FK "ref classes, sections"
        uuid section_id FK "ref sections"
        uuid published_by FK "ref users"
        timestamptz published_at
        varchar status
    }
    classes {
        uuid id PK
    }
    sections {
        uuid id PK
        uuid class_id FK "ref classes"
    }
    class_subjects {
        uuid id PK
    }
    enrollments {
        uuid id PK
        uuid student_id FK "ref students"
    }
    students {
        uuid id PK
    }
    employees {
        uuid id PK
    }
    rooms {
        uuid id PK
    }
    sessions {
        uuid id PK
    }
    terms {
        uuid id PK
    }
    classes ||--o{ exam_classes : "class_id"
    exams ||--o{ exam_classes : "exam_id"
    sections |o--o{ exam_classes : "section_id, class_id"
    class_subjects ||--o{ exam_papers : "class_subject_id"
    exams ||--o{ exam_papers : "exam_id"
    enrollments ||--o{ exam_registrations : "enrollment_id, student_id"
    exams ||--o{ exam_registrations : "exam_id"
    students ||--o{ exam_registrations : "student_id"
    exam_papers ||--o{ exam_schedules : "exam_paper_id"
    employees |o--o{ exam_schedules : "invigilator_id"
    rooms |o--o{ exam_schedules : "room_id"
    sections |o--o{ exam_schedules : "section_id"
    grading_scales |o--o{ exams : "grading_scale_id"
    sessions ||--o{ exams : "session_id"
    terms |o--o{ exams : "term_id"
    grading_scales ||--o{ grade_bands : "grading_scale_id"
    sessions |o--o{ grading_scales : "session_id"
    enrollments ||--o{ marks : "enrollment_id, student_id"
    exam_papers ||--o{ marks : "exam_paper_id"
    students ||--o{ marks : "student_id"
    classes ||--o{ published_results : "class_id"
    exams ||--o{ published_results : "exam_id"
    sections |o--o{ published_results : "section_id, class_id"
    enrollments ||--o{ report_cards : "enrollment_id, student_id"
    exams ||--o{ report_cards : "exam_id"
    students ||--o{ report_cards : "student_id"
```

## fees

**Fees** - `fee_heads`, `fee_structures`, `fee_items`, `student_fees`, `invoices`, `invoice_items`, `payments`, `payment_allocations`, `discounts`, `invoice_adjustments`, `refunds`, `online_payments`, `payment_reminders`, `receipt_templates`.
Referenced from other modules (key only): `students`, `accounts`, `branches`, `classes`, `sessions`, `enrollments`, `parents`.

```mermaid
erDiagram
    fee_heads {
        uuid id PK
        varchar name UK
        text description "nullable"
        varchar category_type
        boolean is_recurring
        uuid account_id FK "ref accounts"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    fee_structures {
        uuid id PK
        varchar name
        uuid session_id FK "ref sessions"
        uuid class_id FK "ref classes"
        uuid branch_id FK "ref branches"
        varchar frequency
        date effective_from
        date effective_to "nullable"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    fee_items {
        uuid id PK
        uuid fee_structure_id FK "ref fee_structures"
        uuid fee_head_id FK "ref fee_heads"
        numeric amount
        boolean is_mandatory
    }
    student_fees {
        uuid id PK
        uuid student_id FK "ref enrollments, students"
        uuid enrollment_id FK "ref enrollments"
        uuid fee_structure_id FK "ref fee_structures"
        date assigned_date
        date effective_from
        date effective_to "nullable"
        boolean is_active
        timestamptz created_at
    }
    invoices {
        uuid id PK
        varchar invoice_number UK
        uuid student_id FK "ref enrollments, students"
        uuid enrollment_id FK "ref enrollments"
        uuid branch_id FK "ref branches"
        varchar billing_period
        date issue_date
        date due_date
        numeric subtotal
        numeric discount_amount
        numeric fine_amount
        numeric total_amount "nullable"
        numeric paid_amount
        numeric balance_amount "nullable"
        varchar status
        uuid generated_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    invoice_items {
        uuid id PK
        uuid invoice_id FK "ref invoices"
        uuid fee_head_id FK "ref fee_heads"
        varchar description
        numeric quantity
        numeric unit_amount
        numeric total_amount "nullable"
    }
    payments {
        uuid id PK
        uuid student_id FK "ref students"
        varchar receipt_number UK
        numeric amount
        timestamptz payment_date
        varchar payment_method
        varchar transaction_reference "nullable"
        varchar provider_reference "nullable"
        uuid collected_by FK "ref users"
        uuid paid_by_parent_id FK "ref parents"
        varchar status
        text notes "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    payment_allocations {
        uuid id PK
        uuid payment_id FK "ref payments"
        uuid invoice_id FK "ref invoices"
        numeric allocated_amount
        timestamptz created_at
    }
    discounts {
        uuid id PK
        uuid student_id FK "ref students"
        uuid fee_head_id FK "ref fee_heads"
        varchar discount_type
        numeric discount_value
        text reason
        uuid approved_by FK "ref users"
        date start_date
        date end_date "nullable"
        timestamptz created_at
    }
    invoice_adjustments {
        uuid id PK
        uuid invoice_id FK "ref invoices"
        varchar adjustment_type
        numeric amount
        text reason
        uuid approved_by FK "ref users"
        timestamptz created_at
    }
    refunds {
        uuid id PK
        uuid payment_id FK "ref payments"
        numeric amount
        date refund_date
        varchar refund_method "nullable"
        text refund_reason
        uuid approved_by FK "ref users"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    online_payments {
        uuid id PK
        uuid payment_id FK "ref payments"
        uuid invoice_id FK "ref invoices"
        varchar provider
        varchar provider_transaction_id "nullable"
        varchar request_reference
        numeric amount
        varchar status
        timestamptz verified_at "nullable"
        jsonb raw_response "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    payment_reminders {
        uuid id PK
        uuid invoice_id FK "ref invoices"
        varchar reminder_type
        varchar channel
        timestamptz scheduled_at
        timestamptz sent_at "nullable"
        varchar status
        timestamptz created_at
    }
    receipt_templates {
        uuid id PK
        varchar template_name UK
        jsonb template_configuration
        boolean is_default
        timestamptz created_at
        timestamptz updated_at
    }
    students {
        uuid id PK
    }
    accounts {
        uuid id PK
    }
    branches {
        uuid id PK
    }
    classes {
        uuid id PK
    }
    sessions {
        uuid id PK
    }
    enrollments {
        uuid id PK
        uuid student_id FK "ref students"
    }
    parents {
        uuid id PK
    }
    fee_heads |o--o{ discounts : "fee_head_id"
    students ||--o{ discounts : "student_id"
    accounts |o--o{ fee_heads : "account_id"
    fee_heads ||--o{ fee_items : "fee_head_id"
    fee_structures ||--o{ fee_items : "fee_structure_id"
    branches |o--o{ fee_structures : "branch_id"
    classes |o--o{ fee_structures : "class_id"
    sessions ||--o{ fee_structures : "session_id"
    invoices ||--o{ invoice_adjustments : "invoice_id"
    fee_heads ||--o{ invoice_items : "fee_head_id"
    invoices ||--o{ invoice_items : "invoice_id"
    branches ||--o{ invoices : "branch_id"
    enrollments ||--o{ invoices : "enrollment_id, student_id"
    students ||--o{ invoices : "student_id"
    invoices |o--o{ online_payments : "invoice_id"
    payments |o--o{ online_payments : "payment_id"
    invoices ||--o{ payment_allocations : "invoice_id"
    payments ||--o{ payment_allocations : "payment_id"
    invoices ||--o{ payment_reminders : "invoice_id"
    parents |o--o{ payments : "paid_by_parent_id"
    students ||--o{ payments : "student_id"
    payments ||--o{ refunds : "payment_id"
    enrollments ||--o{ student_fees : "enrollment_id, student_id"
    fee_structures ||--o{ student_fees : "fee_structure_id"
    students ||--o{ student_fees : "student_id"
```

## accounting

**Accounting** - `accounts`, `accounting_periods`, `journal_entries`, `journal_lines`, `expense_categories`, `expenses`, `transactions`.
Referenced from other modules (key only): `branches`.

```mermaid
erDiagram
    accounts {
        uuid id PK
        varchar account_code UK
        varchar account_name
        varchar account_type
        uuid parent_account_id FK "ref accounts"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    accounting_periods {
        uuid id PK
        varchar name UK
        date start_date UK
        date end_date
        varchar status
        uuid closed_by FK "ref users"
        timestamptz closed_at "nullable"
        timestamptz created_at
    }
    journal_entries {
        uuid id PK
        varchar entry_number UK
        uuid accounting_period_id FK "ref accounting_periods"
        date entry_date
        text description
        varchar source_type "nullable"
        uuid source_id "nullable"
        uuid reversal_of_id FK "ref journal_entries"
        uuid created_by FK "ref users"
        uuid posted_by FK "ref users"
        timestamptz posted_at "nullable"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    journal_lines {
        uuid id PK
        uuid journal_entry_id FK "ref journal_entries"
        uuid account_id FK "ref accounts"
        numeric debit
        numeric credit
        uuid branch_id FK "ref branches"
        text description "nullable"
    }
    expense_categories {
        uuid id PK
        varchar name UK
        text description "nullable"
        uuid account_id FK "ref accounts"
        boolean is_active
        timestamptz created_at
    }
    expenses {
        uuid id PK
        varchar expense_number UK
        uuid category_id FK "ref expense_categories"
        uuid branch_id FK "ref branches"
        numeric amount
        date expense_date
        varchar payment_method
        text description
        text attachment_path "nullable"
        uuid recorded_by FK "ref users"
        uuid approved_by FK "ref users"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    transactions {
        uuid id PK
        varchar transaction_number UK
        varchar transaction_type
        varchar source_type
        uuid source_id
        numeric amount
        date transaction_date
        uuid journal_entry_id FK "ref journal_entries"
        varchar status
        timestamptz created_at
    }
    branches {
        uuid id PK
    }
    accounts |o--o{ accounts : "parent_account_id"
    accounts |o--o{ expense_categories : "account_id"
    branches ||--o{ expenses : "branch_id"
    expense_categories ||--o{ expenses : "category_id"
    accounting_periods ||--o{ journal_entries : "accounting_period_id"
    journal_entries |o--o{ journal_entries : "reversal_of_id"
    accounts ||--o{ journal_lines : "account_id"
    branches |o--o{ journal_lines : "branch_id"
    journal_entries ||--o{ journal_lines : "journal_entry_id"
    journal_entries |o--o{ transactions : "journal_entry_id"
```

## hr-and-payroll

**Hr and payroll** - `salaries`, `salary_components`, `salary_items`, `payroll_runs`, `payslips`, `payslip_adjustments`, `salary_payments`, `leave_balances`, `payslip_files`.
Referenced from other modules (key only): `employees`, `leave_types`, `branches`.

```mermaid
erDiagram
    salaries {
        uuid id PK
        uuid employee_id FK "ref employees"
        numeric basic_salary
        numeric allowances
        numeric deductions
        date effective_from
        date effective_to "nullable"
        text reason "nullable"
        uuid changed_by FK "ref users"
        timestamptz created_at
    }
    salary_components {
        uuid id PK
        varchar name UK
        varchar component_type
        varchar calculation_type
        numeric default_amount
        boolean is_taxable
        boolean is_active
        timestamptz created_at
    }
    salary_items {
        uuid id PK
        uuid employee_id FK "ref employees"
        uuid salary_component_id FK "ref salary_components"
        numeric amount
        date effective_from
        date effective_to "nullable"
        timestamptz created_at
    }
    payroll_runs {
        uuid id PK
        smallint payroll_month
        smallint payroll_year
        uuid branch_id FK "ref branches"
        date start_date
        date end_date
        varchar status
        uuid generated_by FK "ref users"
        uuid approved_by FK "ref users"
        timestamptz approved_at "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    payslips {
        uuid id PK
        uuid payroll_run_id FK "ref payroll_runs"
        uuid employee_id FK "ref employees"
        numeric basic_salary
        numeric allowances
        numeric overtime
        numeric deductions
        numeric net_salary "nullable"
        varchar payment_status
        timestamptz created_at
        timestamptz updated_at
    }
    payslip_adjustments {
        uuid id PK
        uuid payslip_id FK "ref payslips"
        varchar adjustment_type
        numeric amount
        text description
        uuid created_by FK "ref users"
        timestamptz created_at
    }
    salary_payments {
        uuid id PK
        uuid payslip_id FK "ref payslips"
        numeric amount
        date payment_date
        varchar payment_method
        varchar reference "nullable"
        uuid paid_by FK "ref users"
        timestamptz created_at
    }
    leave_balances {
        uuid id PK
        uuid employee_id FK "ref employees"
        uuid leave_type_id FK "ref leave_types"
        smallint academic_or_calendar_year
        numeric allocated_days
        numeric used_days
        numeric remaining_days "nullable"
        timestamptz updated_at
    }
    payslip_files {
        uuid id PK
        uuid payslip_id FK "ref payslips"
        varchar document_type
        text file_path
        timestamptz generated_at
    }
    employees {
        uuid id PK
    }
    leave_types {
        uuid id PK
    }
    branches {
        uuid id PK
    }
    employees ||--o{ leave_balances : "employee_id"
    leave_types ||--o{ leave_balances : "leave_type_id"
    branches |o--o{ payroll_runs : "branch_id"
    payslips ||--o{ payslip_adjustments : "payslip_id"
    payslips ||--o{ payslip_files : "payslip_id"
    employees ||--o{ payslips : "employee_id"
    payroll_runs ||--o{ payslips : "payroll_run_id"
    employees ||--o{ salaries : "employee_id"
    salary_components ||--o{ salary_items : "salary_component_id"
    employees ||--o{ salary_items : "employee_id"
    payslips ||--o{ salary_payments : "payslip_id"
```

## communication-and-notifications

**Communication and notifications** - `announcements`, `announcement_recipients`, `notifications`, `notification_templates`, `notification_preferences`, `delivery_logs`, `conversations`, `conversation_members`, `messages`.
Referenced from other modules (key only): `users`, `branches`, `sessions`, `students`.

```mermaid
erDiagram
    announcements {
        uuid id PK
        varchar title
        text message
        varchar announcement_type
        varchar target_audience
        jsonb target_filter
        uuid branch_id FK "ref branches"
        uuid session_id FK "ref sessions"
        timestamptz publish_at
        timestamptz expires_at "nullable"
        uuid created_by FK "ref users"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    announcement_recipients {
        uuid id PK
        uuid announcement_id FK "ref announcements"
        uuid user_id FK "ref users"
        timestamptz read_at "nullable"
        timestamptz created_at
    }
    notifications {
        uuid id PK
        uuid user_id FK "ref users"
        varchar title
        text body
        varchar notification_type
        varchar reference_type "nullable"
        uuid reference_id "nullable"
        timestamptz read_at "nullable"
        timestamptz created_at
    }
    notification_templates {
        uuid id PK
        varchar template_key
        varchar channel
        varchar language
        varchar title_template "nullable"
        text body_template
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    notification_preferences {
        uuid id PK
        uuid user_id FK "ref users"
        varchar event_key
        varchar channel
        boolean is_enabled
        timestamptz updated_at
    }
    delivery_logs {
        uuid id PK
        uuid notification_id FK "ref notifications"
        uuid user_id FK "ref users"
        varchar channel
        varchar provider
        varchar provider_reference "nullable"
        varchar status
        timestamptz sent_at "nullable"
        text error_message "nullable"
        timestamptz created_at
    }
    conversations {
        uuid id PK
        varchar subject "nullable"
        varchar thread_type
        uuid student_id FK "ref students"
        uuid created_by FK "ref users"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    conversation_members {
        uuid id PK
        uuid conversation_id FK "ref conversations"
        uuid user_id FK "ref users"
        timestamptz joined_at
        timestamptz left_at "nullable"
        timestamptz last_read_at "nullable"
        boolean is_muted
    }
    messages {
        uuid id PK
        uuid conversation_id FK "ref conversations"
        uuid sender_id FK "ref users"
        text message
        text attachment_path "nullable"
        timestamptz sent_at
        timestamptz edited_at "nullable"
        timestamptz deleted_at "nullable"
    }
    users {
        uuid id PK
    }
    branches {
        uuid id PK
    }
    sessions {
        uuid id PK
    }
    students {
        uuid id PK
    }
    announcements ||--o{ announcement_recipients : "announcement_id"
    users ||--o{ announcement_recipients : "user_id"
    branches |o--o{ announcements : "branch_id"
    sessions |o--o{ announcements : "session_id"
    conversations ||--o{ conversation_members : "conversation_id"
    users ||--o{ conversation_members : "user_id"
    students |o--o{ conversations : "student_id"
    notifications |o--o{ delivery_logs : "notification_id"
    users ||--o{ delivery_logs : "user_id"
    users ||--o{ messages : "sender_id"
    conversations ||--o{ messages : "conversation_id"
    users ||--o{ notification_preferences : "user_id"
    users ||--o{ notifications : "user_id"
```

## parent-teacher-app-support

**Parent teacher app support** - `leave_requests`, `user_preferences`.
Referenced from other modules (key only): `guardians`, `parents`, `students`, `users`.

```mermaid
erDiagram
    leave_requests {
        uuid id PK
        uuid student_id FK "ref guardians, students"
        uuid parent_id FK "ref guardians, parents"
        date start_date
        date end_date
        text reason
        varchar status
        uuid reviewed_by FK "ref users"
        timestamptz reviewed_at "nullable"
        text review_remarks "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    user_preferences {
        uuid id PK
        uuid user_id FK "ref users"
        varchar app_type
        varchar language
        varchar theme
        jsonb notification_settings
        jsonb preferences
        timestamptz updated_at
    }
    guardians {
        uuid student_id FK "ref students"
        uuid parent_id FK "ref parents"
    }
    parents {
        uuid id PK
    }
    students {
        uuid id PK
    }
    users {
        uuid id PK
    }
    guardians ||--o{ leave_requests : "student_id, parent_id"
    parents ||--o{ leave_requests : "parent_id"
    students ||--o{ leave_requests : "student_id"
    users ||--o{ user_preferences : "user_id"
```

## library

**Library** - `book_categories`, `books`, `book_copies`, `book_loans`, `book_returns`.
Referenced from other modules (key only): `branches`, `employees`, `students`.

```mermaid
erDiagram
    book_categories {
        uuid id PK
        varchar name UK
        text description "nullable"
        timestamptz created_at
    }
    books {
        uuid id PK
        varchar isbn "nullable"
        varchar title
        varchar author "nullable"
        varchar publisher "nullable"
        uuid category_id FK "ref book_categories"
        varchar edition "nullable"
        smallint publication_year "nullable"
        varchar language "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    book_copies {
        uuid id PK
        uuid book_id FK "ref books"
        varchar accession_number UK
        uuid branch_id FK "ref branches"
        varchar status
        date acquired_date "nullable"
        timestamptz created_at
        timestamptz updated_at
    }
    book_loans {
        uuid id PK
        uuid book_copy_id FK "ref book_copies"
        uuid student_id FK "ref students"
        uuid employee_id FK "ref employees"
        uuid issued_by FK "ref users"
        date issue_date
        date due_date
        varchar status
        timestamptz created_at
    }
    book_returns {
        uuid id PK
        uuid book_loan_id FK, UK "ref book_loans"
        uuid returned_by FK "ref users"
        date return_date
        varchar condition
        numeric fine_amount
        timestamptz created_at
    }
    branches {
        uuid id PK
    }
    employees {
        uuid id PK
    }
    students {
        uuid id PK
    }
    books ||--o{ book_copies : "book_id"
    branches ||--o{ book_copies : "branch_id"
    book_copies ||--o{ book_loans : "book_copy_id"
    employees |o--o{ book_loans : "employee_id"
    students |o--o{ book_loans : "student_id"
    book_loans ||--o| book_returns : "book_loan_id"
    book_categories |o--o{ books : "category_id"
```

## transport

**Transport** - `vehicles`, `drivers`, `routes`, `route_stops`, `student_transport`, `vehicle_maintenance`, `gps_logs`.
Referenced from other modules (key only): `employees`, `branches`, `students`, `expenses`.

```mermaid
erDiagram
    vehicles {
        uuid id PK
        uuid branch_id FK "ref branches"
        varchar registration_number UK
        varchar vehicle_type
        smallint capacity
        varchar model "nullable"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    drivers {
        uuid id PK
        uuid employee_id FK, UK "ref employees"
        varchar license_number UK
        date license_expiry
        timestamptz created_at
        timestamptz updated_at
    }
    routes {
        uuid id PK
        uuid branch_id FK "ref branches"
        varchar route_name
        text description "nullable"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    route_stops {
        uuid id PK
        uuid route_id FK "ref routes"
        varchar stop_name
        numeric latitude "nullable"
        numeric longitude "nullable"
        smallint sequence
        time pickup_time "nullable"
        timestamptz created_at
    }
    student_transport {
        uuid id PK
        uuid student_id FK "ref students"
        uuid route_id FK "ref route_stops, routes"
        uuid pickup_stop_id FK "ref route_stops"
        uuid dropoff_stop_id FK "ref route_stops"
        uuid vehicle_id FK "ref vehicles"
        date start_date
        date end_date "nullable"
        timestamptz created_at
    }
    vehicle_maintenance {
        uuid id PK
        uuid vehicle_id FK "ref vehicles"
        date maintenance_date
        text description
        numeric amount
        varchar status
        uuid expense_id FK "ref expenses"
        timestamptz created_at
    }
    gps_logs {
        uuid id PK
        uuid vehicle_id FK "ref vehicles"
        numeric latitude
        numeric longitude
        numeric speed_kmh "nullable"
        timestamptz recorded_at
    }
    employees {
        uuid id PK
    }
    branches {
        uuid id PK
    }
    students {
        uuid id PK
    }
    expenses {
        uuid id PK
    }
    employees ||--o| drivers : "employee_id"
    vehicles ||--o{ gps_logs : "vehicle_id"
    routes ||--o{ route_stops : "route_id"
    branches ||--o{ routes : "branch_id"
    route_stops ||--o{ student_transport : "dropoff_stop_id, route_id"
    route_stops ||--o{ student_transport : "pickup_stop_id, route_id"
    routes ||--o{ student_transport : "route_id"
    students ||--o{ student_transport : "student_id"
    vehicles |o--o{ student_transport : "vehicle_id"
    expenses |o--o{ vehicle_maintenance : "expense_id"
    vehicles ||--o{ vehicle_maintenance : "vehicle_id"
    branches ||--o{ vehicles : "branch_id"
```

## inventory-and-procurement

**Inventory and procurement** - `item_categories`, `items`, `suppliers`, `purchase_orders`, `purchase_order_items`, `stores`, `stock_movements`, `assets`, `asset_assignments`.
Referenced from other modules (key only): `employees`, `branches`.

```mermaid
erDiagram
    item_categories {
        uuid id PK
        varchar name UK
        text description "nullable"
        timestamptz created_at
    }
    items {
        uuid id PK
        uuid category_id FK "ref item_categories"
        varchar name
        varchar item_code UK
        varchar unit
        numeric minimum_stock
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    suppliers {
        uuid id PK
        varchar name UK
        varchar phone "nullable"
        varchar email "nullable"
        text address "nullable"
        varchar ntn_number "nullable"
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    purchase_orders {
        uuid id PK
        varchar order_number UK
        uuid supplier_id FK "ref suppliers"
        uuid branch_id FK "ref branches"
        date order_date
        varchar status
        numeric total_amount
        uuid created_by FK "ref users"
        uuid approved_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    purchase_order_items {
        uuid id PK
        uuid purchase_order_id FK "ref purchase_orders"
        uuid item_id FK "ref items"
        numeric quantity
        numeric unit_price
        numeric line_total "nullable"
        numeric received_quantity
    }
    stores {
        uuid id PK
        uuid branch_id FK "ref branches"
        varchar name
        timestamptz created_at
    }
    stock_movements {
        uuid id PK
        uuid item_id FK "ref items"
        uuid store_id FK "ref stores"
        varchar movement_type
        numeric quantity
        numeric unit_cost "nullable"
        varchar reference_type "nullable"
        uuid reference_id "nullable"
        text notes "nullable"
        uuid created_by FK "ref users"
        timestamptz movement_date
    }
    assets {
        uuid id PK
        varchar asset_code UK
        varchar name
        uuid category_id FK "ref item_categories"
        uuid branch_id FK "ref branches"
        date purchase_date "nullable"
        numeric purchase_cost "nullable"
        varchar status
        timestamptz created_at
        timestamptz updated_at
    }
    asset_assignments {
        uuid id PK
        uuid asset_id FK "ref assets"
        uuid employee_id FK "ref employees"
        date assigned_date
        date returned_date "nullable"
        uuid assigned_by FK "ref users"
        timestamptz created_at
    }
    employees {
        uuid id PK
    }
    branches {
        uuid id PK
    }
    assets ||--o{ asset_assignments : "asset_id"
    employees ||--o{ asset_assignments : "employee_id"
    branches ||--o{ assets : "branch_id"
    item_categories ||--o{ assets : "category_id"
    item_categories ||--o{ items : "category_id"
    items ||--o{ purchase_order_items : "item_id"
    purchase_orders ||--o{ purchase_order_items : "purchase_order_id"
    branches ||--o{ purchase_orders : "branch_id"
    suppliers ||--o{ purchase_orders : "supplier_id"
    items ||--o{ stock_movements : "item_id"
    stores ||--o{ stock_movements : "store_id"
    branches ||--o{ stores : "branch_id"
```

## audit-integrations-privacy

**Audit integrations privacy** - `audit_logs`, `integrations`, `webhooks`, `exports`, `consents`, `retention_rules`.
Referenced from other modules (key only): `users`.

```mermaid
erDiagram
    audit_logs {
        uuid id PK
        uuid user_id FK "ref users"
        varchar action
        varchar module
        varchar entity_type
        uuid entity_id "nullable"
        jsonb old_values "nullable"
        jsonb new_values "nullable"
        inet ip_address "nullable"
        text user_agent "nullable"
        timestamptz created_at
    }
    integrations {
        uuid id PK
        varchar provider
        varchar integration_type
        varchar credentials_secret_ref "nullable"
        jsonb configuration
        varchar status
        uuid configured_by FK "ref users"
        timestamptz created_at
        timestamptz updated_at
    }
    webhooks {
        uuid id PK
        varchar provider
        varchar event_id
        varchar event_type
        jsonb payload
        boolean signature_valid "nullable"
        varchar processing_status
        text error_message "nullable"
        timestamptz received_at
        timestamptz processed_at "nullable"
    }
    exports {
        uuid id PK
        uuid requested_by FK "ref users"
        varchar export_type
        jsonb filters
        text file_path "nullable"
        varchar status
        text error_message "nullable"
        timestamptz completed_at "nullable"
        timestamptz expires_at "nullable"
        timestamptz created_at
    }
    consents {
        uuid id PK
        uuid user_id FK "ref users"
        varchar consent_type
        varchar consent_version
        timestamptz accepted_at
        timestamptz revoked_at "nullable"
        inet ip_address "nullable"
    }
    retention_rules {
        uuid id PK
        varchar entity_type UK
        integer retention_period_days
        varchar action_after_expiry
        boolean is_active
        timestamptz created_at
        timestamptz updated_at
    }
    users {
        uuid id PK
    }
    users |o--o{ audit_logs : "user_id"
    users ||--o{ consents : "user_id"
```
