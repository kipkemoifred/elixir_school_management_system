# School Management System — Implementation Plan

**Stack:** Phoenix (API only) · Ecto/PostgreSQL · Absinthe GraphQL · Oban · UmiJS Max + Ant Design Pro · Apollo Client
**Toolchain:** OTP 26.2.2 + Elixir 1.18.4 (already installed via asdf, pinned in `.tool-versions`). An OTP 27 upgrade can wait.
**Decisions so far:** multi-school SaaS in one shared DB (`school_id` on every row) · monorepo · staff log in with email and password, parents with phone + OTP · Kenyan CBC and 8-4-4 curricula · M-Pesa (Daraja) · Africa's Talking SMS
**First market:** private CBC primary and junior secondary schools. **First product:** Fees + M-Pesa + SMS, then report cards (see §8).

---

## 1. Toolchain

| Tool | Version | Note |
|---|---|---|
| Erlang/OTP | 26.2.2 | Installed via asdf. OTP 27 is optional later. |
| Elixir | 1.18.4-otp-26 | Installed via asdf |
| Phoenix | 1.8.x | `mix phx.new backend --no-html --no-assets --no-mailer --binary-id` |
| PostgreSQL | 18 (installed) | — |
| Node | 22 (installed) | npm (low disk space; pnpm is optional later) |

### Backend dependencies

| Purpose | Package |
|---|---|
| GraphQL | `absinthe`, `absinthe_plug`, `absinthe_phoenix` (subscriptions), `absinthe_relay` (cursor pagination) |
| Batching | `dataloader` (stops N+1 queries) |
| Auth | `argon2_elixir` (passwords), `joken` (JWT access tokens), `hammer` (OTP and login rate limits) |
| Jobs | `oban` (SMS, M-Pesa, PDF generation, reminders, reconciliation) |
| HTTP | `req` (Daraja and Africa's Talking) |
| Money and time | `decimal`, `tz` (Africa/Nairobi) |
| PDF | `chromic_pdf` (report cards, receipts, statements) |
| Files | `ex_aws_s3`, or local disk in dev |
| Tests | `ex_machina`, `mox`, `excoveralls` |
| Quality | `credo`, `dialyxir`, `sobelow` |

### Monorepo layout

```
elixir_school_management_system/
├── backend/            # Phoenix API (school_ms, school_ms_web)
├── frontend/           # Umi Max + Ant Design Pro
├── schema.graphql      # SDL dumped by backend, consumed by frontend codegen
├── docker-compose.yml  # postgres, (minio), backend, frontend
└── docs/
```

---

## 2. Backend architecture (modular monolith)

```
lib/school_ms/
  accounts/       users, credentials, OTP, sessions/refresh tokens, roles & memberships
  schools/        schools, academic_years, terms, settings (curriculum, grading, paybill)
  students/       students, guardians (parents), student_guardians, admissions, enrolments
  staff/          staff profiles, teacher assignments
  academics/      grade_levels, streams (classes), subjects, curricula, timetables (later)
  attendance/     registers, attendance_records, staff_attendance
  assessments/    exams, assessment_items, marks, grading_scales, cbc_rubrics, report_cards
  finance/        fee_items, fee_structures, invoices, invoice_lines, payments, allocations, ledger
  payments/mpesa/ Daraja client, STK push, C2B confirmation/validation, reconciliation
  communications/ messages, templates, notifications, sms (Africa's Talking adapter)
  audit/          audit_log (who changed what, when)
  tenancy.ex      current-school scoping helpers
lib/school_ms_web/
  schema.ex       Absinthe root (imports per-context type modules)
  schema/         accounts_types.ex, students_types.ex, finance_types.ex, ...
  resolvers/      thin: call contexts, never Repo directly
  middleware/     Authenticate, Authorize, ChangesetErrors, TenantScope
  controllers/    webhooks/mpesa_controller.ex, files_controller.ex (PDF downloads)
  channels/       user_socket.ex (Absinthe subscriptions, JWT-authenticated)
```

Rules:
- Resolvers call **context functions only**. Contexts never call each other's Repo queries; they call each other's public functions.
- Every context function that touches tenant data takes a `%Scope{user, school_id, roles}` as its first argument. Phoenix 1.8's `phx.gen.auth` uses the same scope pattern.

### 2.1 Multi-tenancy (shared DB)

- Every tenant table has `school_id uuid not null references schools`, and every unique index includes it, e.g. `unique(school_id, admission_no)`.
- `Repo.prepare_query/3` raises if a query on a tenant schema has no `school_id` filter, unless `skip_tenant: true` is passed (used by the super admin and by migrations).
- An `Authenticate` middleware puts `%Scope{}` into the Absinthe context. `school_id` comes from the user's active membership and is **never taken from client input**.
- Later hardening: Postgres Row-Level Security policies on `current_setting('app.school_id')`.

### 2.2 RBAC

```
users ──< memberships >── schools
            role: super_admin | school_admin | head_teacher | teacher | accountant
                  | librarian | parent | student | transport_manager
```

- A user can hold several memberships, e.g. a teacher who is also a parent at the same school.
- Permissions live in code, in `SchoolMs.Policy.can?(scope, action, resource)`:
  - Teachers can mark attendance and enter marks **only for streams/subjects they are assigned to**.
  - Parents can read data **only for students linked through `student_guardians`**.
  - Accountants can do anything in finance and only read student profiles.
- An Absinthe `Authorize` middleware runs per field and mutation: `middleware Authorize, :record_payment`.
- The `me { permissions }` query returns a flat list of permissions. The frontend `access.ts` is derived from it, so there's a single source of truth.

### 2.3 Authentication

| Actor | Flow |
|---|---|
| Staff | `login(email, password)` → access JWT (15 min) + refresh token (opaque, hashed in DB, 30 days, rotated on use) |
| Parent | `requestOtp(phone)` → 6-digit code by SMS (hashed, 5 min TTL, max 5 attempts, rate-limited per phone and IP) → `verifyOtp(phone, code)` → tokens |
| Student | *Assumption:* admission no + school code + PIN issued by the school, since many students have no phone. This can be switched off per school. |

Other details:
- Phone numbers are normalised to E.164 (`+2547XXXXXXXX`) on write.
- Mutations: `refreshToken`, `logout` (revokes the refresh token), `switchSchool(schoolId)` for multi-membership users.

---

## 3. Core data model (MVP)

**Schools**
- `schools` (name, code, county, curriculum_modes[], paybill/till, sms_sender_id, logo)
- `academic_years` (school, name "2027", starts_on, ends_on, current?)
- `terms` (academic_year, number 1–3, starts_on, ends_on)

**People**
- `users` (email?, phone?, password_hash?, name, status). A user may have only a phone.
- `students` (school, admission_no, names, dob, gender, upi/nemis_no, photo, status: active/transferred/graduated/suspended, admitted_on)
- `guardians` (school, user_id?, names, phone, email, id_no?, occupation)
- `student_guardians` (student, guardian, relationship, primary_contact?, fee_payer?)
- `staff` (school, user_id, staff_no, tsc_no?, role_title, employment details)

**Academics**
- `grade_levels` (school, name "Grade 7"/"Form 3", curriculum: cbc | 844, order)
- `streams` (grade_level, academic_year, name "7 East", class_teacher_id)
- `subjects` (school, code, name, curriculum, grade_levels[])
- `enrolments` (student, stream, academic_year): the history of which class a student was in each year
- `teaching_assignments` (staff, stream, subject, academic_year)

**Attendance**
- `attendance_records` (school, student, stream, date, session: am/pm/lesson, status: present/absent/late/excused, marked_by, remark)
- Unique index on `(student_id, date, session)`.
- Staff attendance follows the same shape later.

**Assessments**
- `grading_scales` + `grade_bands` (min, max, grade, points, remark): configurable per school, used for 8-4-4 (A … E, 12-point).
- `cbc_rubric_levels`: EE / ME / AE / BE with descriptors. CBC uses strands and sub-strands.
- `exams` (term, name "Mid-Term", type: cat/endterm/formative, grade_levels, weight)
- `marks` (exam, student, subject, score Decimal | rubric_level, entered_by, locked?)
- `report_cards` (student, term, status: draft/published, pdf_key, computed JSON snapshot, class_position, mean)

**Finance** (all money is stored as **integer cents in KES**, `bigint`; never floats)
- `fee_items` (Tuition, Boarding, Transport, Lunch …)
- `fee_structures` (grade_level, term, lines: fee_item + amount). Optional items such as transport are assigned per student.
- `invoices` (student, term, number, total, status: open/partial/paid/void, due_on), `invoice_lines`
- `payments` (student, amount, method: mpesa/bank/cash/cheque, reference unique per school, paid_at, received_by, source: stk/c2b/manual)
- `payment_allocations` (payment → invoice, amount). Payments are applied to the oldest open invoices first, and any overpayment stays as credit.
- `ledger_entries`: an append-only double-entry record of debits (invoices) and credits (payments, waivers). It is the source of truth for balances and statements.
- `mpesa_transactions` holds the raw callback payload plus checkout_request_id and receipt no, for audit and reconciliation.

**Communications and audit**
- `sms_messages` (to, body, status, provider_id, cost, related_type/id), `message_templates`, `announcements`
- `audit_log` (actor, school, action, resource, before/after jsonb, ip)

**Promotion / year rollover**: an Oban job copies streams to the new year and creates new `enrolments` (Grade 7 → 8, final class → alumni).

---

## 4. GraphQL API design

Conventions:
- Each context has its own type module, imported into `SchoolMsWeb.Schema`.
- Lists use **Relay connections**: `students(first, after, filter: StudentFilter)`.
- Mutations return payloads such as `{ student, errors: [FieldError{field, message}] }`. A middleware converts Ecto changeset errors into these, so the frontend maps them straight onto ProForm fields.
- Dataloader sources are set up per context (`Students`, `Academics`, `Finance`, …) to batch associations.
- Query complexity and depth limits are on (`Absinthe.Phase.Document.Complexity`).
- `mix absinthe.schema.sdl ../schema.graphql` runs in CI, and CI fails if the file changes without being committed.

Sample surface:

```graphql
type Query {
  me: Me!
  students(first: Int, after: String, filter: StudentFilter): StudentConnection!
  student(id: ID!): Student
  streams(academicYearId: ID): [Stream!]!
  attendanceRegister(streamId: ID!, date: Date!, session: Session!): Register!
  studentStatement(studentId: ID!): Statement!        # invoices + payments + running balance
  feeArrears(filter: ArrearsFilter): ArrearsConnection!
  examMarksSheet(examId: ID!, streamId: ID!, subjectId: ID!): MarksSheet!
  myChildren: [Student!]!                             # parent portal
}

type Mutation {
  login(input: LoginInput!): AuthPayload!
  requestOtp(phone: String!): OkPayload!
  verifyOtp(phone: String!, code: String!): AuthPayload!
  admitStudent(input: AdmitStudentInput!): StudentPayload!
  linkGuardian(input: LinkGuardianInput!): StudentPayload!
  markAttendance(input: MarkAttendanceInput!): RegisterPayload!   # bulk, whole stream
  generateTermInvoices(termId: ID!, gradeLevelIds: [ID!]): JobPayload!
  recordPayment(input: ManualPaymentInput!): PaymentPayload!
  initiateMpesaPayment(studentId: ID!, phone: String!, amount: Int!): StkPayload!
  enterMarks(input: EnterMarksInput!): MarksSheetPayload!
  publishReportCards(termId: ID!, streamId: ID!): JobPayload!
}

type Subscription {
  paymentReceived(studentId: ID): Payment!     # live STK result on the parent/cashier screen
  jobProgress(jobId: ID!): JobProgress!        # invoice generation, report card PDFs
}
```

PDFs and uploads go over **REST**, not GraphQL. Examples: `GET /files/report_cards/:id.pdf` with a signed, short-lived URL, and `POST /uploads/students/:id/photo`.

---

## 5. M-Pesa (Daraja) flow

**STK Push** (parent or cashier starts it from the app):
1. The `initiateMpesaPayment` mutation creates an `mpesa_transactions` row with status `pending`.
2. An Oban job calls Daraja `stkpush`, then stores `CheckoutRequestID`.
3. Safaricom posts to `POST /webhooks/mpesa/stk_callback/:school_token`. The handler:
   - checks the source IP allowlist and the per-school token in the path;
   - stores the raw payload, then enqueues `ProcessMpesaCallback`.
4. The job runs **idempotently** keyed on `MpesaReceiptNumber`. It creates the payment, allocates it to invoices, posts the ledger entries, publishes `paymentReceived`, and sends an SMS receipt.

**C2B Paybill** (parent pays from their phone with *Account = admission number*):
- `/webhooks/mpesa/c2b/validation` rejects unknown admission numbers.
- `/webhooks/mpesa/c2b/confirmation` follows the same idempotent processing.
- Payments that can't be matched go to an "unallocated" queue in the UI for the accountant.

**Reconciliation and setup:**
- A nightly Oban cron job queries the transaction status of pending STK requests older than 2 minutes.
- In dev, use the Daraja sandbox plus a tunnel (ngrok or cloudflared) for callbacks.
- Credentials are stored **per school**, encrypted with `cloak_ecto`.

---

## 6. SMS (Africa's Talking)

- A `SchoolMs.SMS` behaviour with `AfricasTalking` and `Log` (dev/test) adapters, mocked with Mox in tests.
- Every send goes through Oban on the `sms` queue with rate limiting and retries. Delivery reports come back through a webhook.
- Triggers:
  - OTP
  - absence alert (after a register is submitted)
  - payment receipt
  - fee reminders (cron, balances above a threshold)
  - results published
  - broadcast announcements
- Each school has its own sender ID and SMS credit balance, so usage can be billed.

---

## 7. Frontend (Umi Max + Ant Design Pro)

```
frontend/src/
  app.tsx            # getInitialState → `me` query; rootContainer wraps ApolloProvider; layout config
  access.ts          # derives flags from me.permissions
  apollo/            # client, authLink (JWT), refresh-on-401 link, ws link (phoenix socket + @absinthe/socket-apollo-link)
  gql/               # generated by @graphql-codegen/client-preset from ../schema.graphql
  pages/
    auth/            # Login (staff), ParentLogin (phone → OTP)
    dashboard/       # per-role widgets
    students/        # ProTable list, admission ProForm (StepsForm), profile tabs: info/guardians/attendance/fees/results
    staff/
    academics/       # years/terms, grade levels, streams, subjects, assignments
    attendance/      # register grid per stream (bulk mark), reports
    finance/         # fee structures, invoices, record payment, statements, arrears, unallocated M-Pesa
    assessments/     # exams, marks-entry spreadsheet grid, grading scales, report cards
    communications/  # announcements, SMS logs
    portal/          # parent/student mobile-first views: children, fees + pay via M-Pesa, results, attendance
  .umirc.ts / config/routes.ts   # every route has `access: 'canManageFinance'` etc.
```

- Codegen runs with `pnpm codegen --watch` during development, so every query is fully typed.
- Use Apollo `fetchPolicy: 'cache-and-network'` for lists. Mutations update the cache, or refetch for bulk operations.
- The parent portal is its own route group with a simple mobile layout, not the ProLayout sidebar. It could become a PWA later.

---

## 8. Delivery plan

The aim is to reach the **smallest product a school will pay for**, put it in front of pilot schools, and let them decide what comes next. Each phase ends with a working, tested vertical slice: migrations, context, GraphQL, UI and tests.

### Release 1: sellable product (about 2–3 months solo, full time)

> **Status (2026-12-16):** Phases 0–6 are implemented, with tests and seed data; see
> [TESTING_GUIDE.md](TESTING_GUIDE.md). Shortcuts taken: PDFs use the browser's
> *Save as PDF*, M-Pesa C2B is processed synchronously (idempotent), invoicing runs
> inline, and there is no Dataloader yet. Next: a pilot deployment.

Roles in use: **Super Admin, School Admin, Bursar (accountant), Teacher**. The other roles exist in the enum but are unused for now.

| # | Phase | Scope | Exit criteria |
|---|---|---|---|
| 0 | **Foundation** | Pin OTP 26 / Elixir 1.18; scaffold Phoenix API + Umi Max; docker-compose Postgres; Absinthe + Dataloader; codegen pipeline; Oban; CI (format, credo, tests, schema drift) | `query { health }` works end to end from a Umi page through Apollo |
| 1 | **Auth, tenancy, roles** | users, schools, memberships, staff email/password login, refresh tokens, `Scope`, tenant guard in `Repo.prepare_query`, Policy + `Authorize` middleware, super admin onboarding a school, `access.ts` from `me.permissions` | Cross-tenant test suite passes; a teacher cannot reach bursar routes |
| 2 | **School setup + Excel import** | academic years and terms, grade levels, streams, subjects, `student_subjects` (default = all subjects of the grade), students, guardians, `student_guardians`, enrolments; **XLSX/CSV import with a validation preview** (row errors shown before commit) | A real school's student list (≈500 rows) imports cleanly, with duplicates and bad phone numbers flagged |
| 3 | **Fees core** | fee items, fee structures per grade/term, bulk term invoicing (Oban job), **opening balance import**, append-only ledger, manual cash/bank payments, oldest-first allocation, simple **fee adjustments** (discount/waiver/bursary with reason + approver), statement PDF, arrears list per stream | Property tests: balance = invoices − payments − adjustments, always; statement matches the ledger |
| 4 | **M-Pesa paybill + SMS** | Africa's Talking adapter + SMS log + per-school SMS credits; Daraja **C2B** validation/confirmation (account = admission no), idempotent on receipt no, auto-allocate, **SMS receipt**, unmatched-payments queue, **bulk SMS reminder to defaulters**, nightly reconciliation report | A sandbox paybill payment is matched, allocated and receipted by SMS with no human input; a replayed callback creates no duplicate |
| — | **🚩 Pilot starts** | Deploy to production (HTTPS callbacks, daily backups with a tested restore, Sentry, payment audit log). Put **1–3 schools** on fees during a live term while phase 5 is built. | A bursar runs a full week of collections in the system |
| 5 | **Exams + report cards** | CBC rubric levels (EE/ME/AE/BE) + configurable grading scale, exams, fast marks-entry grid per subject/stream, approve → lock, class/head teacher remarks, **`term_results` snapshot on publish**, report card PDF batch, results SMS | A full term of report cards for a stream is generated, published and SMS-notified |
| 6 | **Parent page** | Phone + OTP login (rate-limited); **one** mobile page: children, balance, statement PDF, published report cards; `withhold_results_if_balance_over` setting | A parent logs in by OTP and sees only their own children |

**Not compromised in Release 1, even though the scope is small:** `school_id` everywhere, money as integer cents, the append-only ledger, idempotent webhooks, payments never deleted, backups.

### Release 2: after the first paying schools (let pilot feedback set the order)

- **Payments:** M-Pesa STK push from the parent page + `paymentReceived` subscription; refunds and credit notes; bank statement import and matching; daily collection report by method
- **Attendance:** registers, absence SMS, reports
- **Full portals:** parent and student portals with `academicHistory`, `subjectTrend`, transcript PDF, attendance view, `show_fees_to_students`
- **Head Teacher role + results analysis:** subject means, stream comparison, improvement
- **Student lifecycle:** transfers, leaving certificate, clearance, alumni; academic calendar
- **Guardian edge cases:** multi-school parent with child switcher, shared phones, verified phone-number change
- **Communications:** two-way parent–teacher messaging, announcements, in-app notifications
- **SaaS billing (super admin):** per-student-per-term subscription, SMS credit top-ups, suspension
- **Printables:** ID cards, admission letters, class lists

### Release 3: expanding the market

- **Public schools:** fee vote heads, capitation tracking, statutory reports
- **Secondary / senior school:** elective subject selection, CBC senior school pathways, subject combinations (the `student_subjects` table already exists)
- **CBC depth:** KPSEA/KJSEA school-based assessment exports, portfolios, co-curricular assessment, special-needs learners (IEPs)
- **Admissions pipeline:** enquiry → application → entrance test → offer → admit
- **Safeguarding:** authorised pickup people, gate check-in/out, discipline and medical records, consent records
- **Operations:** timetable, homework, schemes of work; library, transport, boarding, inventory; payroll, leave, expenses
- **Platform:** NEMIS/KNEC exports, offline PWA attendance and marks entry, Swahili, Postgres RLS

---

## 9. Testing strategy

- **Contexts:** ExUnit + ex_machina factories. Each context has a test asserting that a query without a scope cannot see another school's data.
- **GraphQL:** run documents through `Absinthe.run/3` with a built scope, testing authorisation for every role (a table-driven permissions matrix).
- **Finance:** property tests with `stream_data` for allocation and ledger invariants, e.g. that a balance never drifts.
- **Integrations:** Mox for the Daraja and SMS clients; recorded callback fixtures from the sandbox.
- **Frontend:** Vitest for utilities and access, plus Playwright smoke tests for the login → admit → invoice → pay flow.

---

## 10. Risks and decisions to keep in mind

- **Kenya Data Protection Act 2019:** you are processing minors' data. Store only what's needed, keep the audit log, encrypt sensitive columns, and register with ODPC before going commercial.
- **Money:** use integer cents everywhere, keep the ledger append-only, and never edit a payment; reverse it with a contra entry instead.
- **Idempotency:** every webhook and job is keyed by an external reference, because Safaricom does retry.
- **Curriculum transition:** a school can run CBC (junior and senior school) and 8-4-4 at the same time, so curriculum is set on `grade_level`, not on the school.
- **Academic history:** never overwrite a student's class. Always add `enrolments`, so past report cards and fee statements stay correct.

---

## 11. Who sees what (portal visibility)

| Data | Parent | Student | Notes |
|---|---|---|---|
| Marks and report cards | ✅ published only | ✅ published only | Drafts are never visible. Teachers enter marks → HOD approves → head teacher publishes. |
| Results history across all years | ✅ | ✅ | Comes from `term_results` snapshots (see below) |
| Performance trends (subject and mean over terms) | ✅ | ✅ | Line charts per subject; position in stream over time |
| Fee balance / arrears | ✅ | ⚙️ school setting | Many schools hide fees from students. The setting is `show_fees_to_students`. |
| Invoices, statement, receipts | ✅ | ⚙️ same setting | Downloadable PDF statement |
| Pay via M-Pesa | ✅ | ❌ | — |
| Attendance | ✅ | ✅ | — |
| Teacher and class-teacher remarks | ✅ | ✅ | Shown on the report card |
| Discipline and health records | ✅ summary | ❌ | Restricted fields |
| Announcements and messages | ✅ | ✅ | — |

**Withholding results for arrears.** This is common in Kenya but sensitive, so it's a per-school setting, `withhold_results_if_balance_over` (KES amount, or `nil` to disable). When it triggers, the portal still shows that results exist, plus the balance and a "Pay now" button, but hides the marks. Staff can always see everything.

**Multi-year performance: `term_results` snapshot.** When report cards are published, write an immutable row per student per term:
- `student_id`, `term_id`, `stream_id`, `curriculum`
- `mean_score`, `mean_grade`, `points`, `stream_position`, `stream_size`, `grade_position`
- `subjects` (jsonb: score, grade or rubric level, teacher remark per subject)
- `class_teacher_remark`, `head_teacher_remark`, `published_at`

Why a snapshot:
- Later changes to grading scales, subjects or stream membership do **not** rewrite history.
- Multi-year queries are cheap, with no recomputing over the raw `marks`.

GraphQL:
- `academicHistory(studentId)` returns `[TermResult]`, grouped by year
- `subjectTrend(studentId, subjectId)`
- `Student.transcript` gives a PDF covering every year at the school, which is also useful for transfers and leaving

---

## 12. Gaps added to the plan

> **Note:** §8 now decides *when* each item gets built. The tiers below are the original gap analysis, kept as background. Where they disagree with §8, follow §8.

### Tier 1: add to the MVP (the system feels broken without these)

| Gap | Why it matters | Phase |
|---|---|---|
| **Fee balance carry-forward** | Arrears from Term 1 must roll into Term 2 and across years. This comes naturally from the ledger; the statement shows the brought-forward amount. | 5 |
| **Bursaries, scholarships, waivers, sibling discounts** | Very common (CDF and county bursaries). Modelled as `fee_adjustments` (credit ledger entries) with approval and a reason. | 5 |
| **Refunds and credit notes** | Overpayments, students who leave mid-term | 5 |
| **Bank / cash payments + bank-slip reconciliation** | Not everyone pays via M-Pesa. Import bank statement CSVs and match against payments. | 5 |
| **Collection reports** | Daily collections by method, arrears by class, defaulters list for SMS reminders | 5 |
| **Marks approval workflow + lock** | Stops teachers editing marks after publication. Every edit goes into the audit log. | 6 |
| **Report card remarks** | Class teacher and head teacher comments; auto-suggested by grade band | 6 |
| **Results analysis** | Subject means, stream comparison, top/bottom students, improvement index (the head teacher's main need) | 6 |
| **Guardian edge cases** | Two guardians sharing one phone; a parent with children in different schools on the platform (one login, child switcher); changing a parent's phone number (admin-verified, since OTP is tied to the phone) | 1 / 3 |
| **Student lifecycle** | Transfer in/out, leaving certificate, clearance (fees, library, books) before exit, graduation → alumni | 3 |
| **Emergency contacts and medical info** | Allergies, conditions, blood group: restricted fields, visible to admin and class teacher | 3 |
| **Academic calendar** | Holidays and closures, so attendance doesn't count them; term dates drive invoicing | 2 |
| **Soft delete + data export** | Never hard-delete students or payments; a school can export all its data (also a DPA requirement) | 8 |
| **Tested backups and restore** | Losing fee records is fatal. Run daily `pg_dump` + WAL archiving and rehearse a restore. | 8 |

### Tier 2: soon after the MVP

- **Two-way parent–teacher messaging:** a thread per student with read receipts. In-app first, with an SMS fallback.
- **Discipline records:** incidents, actions taken, parent notified.
- **Timetable:** lessons per stream, teacher clashes. It also enables per-lesson attendance.
- **Homework and assignments:** a CBC portfolio/evidence upload per strand.
- **Schemes of work and lesson plans:** CBC teachers are required to keep them.
- **Document storage per student:** birth certificate, previous report forms, transfer letters.
- **In-app and push notifications:** a `notifications` table, an Absinthe subscription, and web push for the PWA.
- **SaaS billing (super admin):** a per-school subscription (per active student per term), SMS credit top-ups, and suspension of schools that don't pay.

### Tier 3: later

- Library, transport, hostel/boarding (dorm allocation, exeats), and inventory/stores
- Staff payroll and leave, PAYE, NSSF, SHIF statutory deductions, and expenses/petty cash
- NEMIS/UPI sync, KNEC candidate registration exports
- Offline-capable attendance and marks entry (PWA + sync queue) for low-connectivity schools
- Swahili localisation (`umi` locale + Gettext)
