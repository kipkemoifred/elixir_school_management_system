# Testing guide — Release 1 (Fees, M-Pesa, SMS, Report cards, Parent portal)

This guide walks through every feature a school pays for, in the order a bursar,
teacher, head teacher and parent would use them. Each step says what you should see.
Allow about 45 minutes for the whole thing.

---

## 0. Start everything

You need PostgreSQL on `localhost:5432` (user `postgres` / password `postgres`).

```bash
cd backend && mix setup          # first time: deps, database, migrations, demo data
cd backend && mix ecto.reset     # any time later: wipe and reload the demo data
cd backend && mix phx.server     # API on http://localhost:4000
```

```bash
cd frontend && npm install       # first time
cd frontend && npm run dev       # app on http://localhost:8000
```

**Demo logins** are listed at the top of [`backend/priv/repo/seeds.exs`](../backend/priv/repo/seeds.exs).
They are development-only accounts; all staff share one demo password.

| Who | Login | What they can do |
|---|---|---|
| Platform owner (you) | `owner@schoolms.test` | Onboard schools |
| School admin | `admin@sunrise.test` | Everything in Sunrise Academy |
| Bursar | `bursar@sunrise.test` | Fees, payments, M-Pesa, SMS |
| Teacher | `teacher@sunrise.test` | Marks for Mathematics in 7 East / 7 West; class teacher of 7 East |
| Parent | phone `0711000001` | Two children: SR001 Amani, SR002 Wanjiru |

**Where SMS go in development:** nothing is actually sent. Every message is
written to the backend terminal (`[SMS → +2547…]`) and listed under **SMS log**
(admin/bursar). That is also where you read a parent's login code.

**What the demo data contains:** Sunrise Academy, 40 students in 7 East / 7 West / 8 East,
a parent for each, 2025 classes and a published *End of Year 2025* exam (history),
Term 3 2026 fees invoiced, ~27 payments (cash, bank, M-Pesa), a bursary, some
opening balances, one M-Pesa payment with a wrong account number, and a draft
*End Term* 2026 exam with marks already entered.

---

## 1. Bursar: daily fee collection (the main selling point)

Log in as the **bursar**.

1. **Dashboard** → shows *Collected today* split by M-Pesa / bank / cash, total
   arrears, and a yellow banner: *1 M-Pesa payment could not be matched*.
2. **Finance → Payments → Record payment**: pick `SR003`, KES 5,000, Cash, leave
   *Reference* empty → *Saved KES 5,000 · receipt CASH-XXXX*.
   - Open **SMS log**: a *Receipt* to the parent with the new balance.
   - Try recording a **bank** payment with the same reference twice → second one fails
     with *"has already been recorded — this payment may be a duplicate"*.
3. **Students → SR003 → Fees tab**: the statement shows invoice, payments and a
   running balance that matches the list.
4. **Bursary / discount / charge** on the same student: *Reduce balance*, KES 2,000,
   reason "Sibling discount" → the balance drops and the reason shows on the statement.
5. **Print statement** → a clean A4 page with *How to pay: Paybill 600123, Account SR003*.
   Use the browser's *Save as PDF*.

## 2. M-Pesa Paybill (automatic matching)

Still as the **bursar**, go to **Finance → M-Pesa**.

1. **Unmatched (1)**: the parent typed `SR10`. Click **Assign to student** → choose
   `SR010` → *Payment assigned and receipt sent*. The queue is now empty and SR010's
   balance went down by KES 10,000.
2. **Setup & test → Simulate a Paybill payment**: account `sr005` (lower case on
   purpose), KES 3,000 → *Matched automatically*. Check **Payments**: it is there as
   `MPESA · Paybill`, recorded by *Automatic*, and the parent got a receipt SMS.
3. Simulate again with account `XYZ999` → *Needs a student*; it appears in Unmatched.

**Test exactly what Safaricom sends** (same code path as production). Log in as the
**admin** and go to M-Pesa → Setup & test to copy the confirmation URL, then:

```bash
curl -s -X POST "PASTE-CONFIRMATION-URL-HERE" -H 'content-type: application/json' -d '{"TransactionType":"Pay Bill","TransID":"TEST123ABC","TransTime":"20261216100000","TransAmount":"2500.00","BusinessShortCode":"600123","BillRefNumber":"SR007","MSISDN":"254700000000","FirstName":"TEST"}'
```

You should get `{"ResultCode":0,"ResultDesc":"Accepted"}`. Run the **same command
again**: still `Accepted`, but **no second payment** is created (Safaricom retries
callbacks; this protects you from double-counting).

## 3. Arrears and SMS reminders

**Finance → Fee arrears**

1. Everyone who owes fees, largest first, with the parent's phone.
2. Filter by class `7 East` and *Owing at least* `10000`.
3. **SMS reminders** → confirm → *Reminders queued for N parent(s)*. In **SMS log** each
   says: *"…fee balance is KES X. Pay via M-Pesa Paybill 600123, Account SR0XX."*

## 4. Fee structure and invoicing a term

Log in as **admin** (or bursar).

1. **Finance → Fee structure** opens on Term 3 2026: Grade 7 = KES 26,000, Grade 8 = KES 28,000.
2. **Generate invoices** → *0 invoices created*: every enrolled student already has
   a Term 3 invoice, so re-running never double-bills.
3. Admit a new student (next section), come back, **Generate invoices** again → *1 created*.

To bill a new term: **Setup → Years & terms** → add the year/term → set amounts
here → Generate invoices. Unpaid balances carry over automatically (the statement
is one running ledger).

## 5. Students: admit, import from Excel, parents

As **admin**:

1. **Students → Admit student**: admission no. `SR100`, name, class `7 West`, parent
   name + phone `0722 123 456` → you land on the student's page; the phone is
   stored as `+254722123456`.
2. **Import from Excel/CSV → Download a template**. Open it, add a few rows, save as CSV.
   - **Check file** → *All N rows are valid*. Then **Import N students**.
   - Now break it: repeat an admission number, use stream `9 West`, a phone `12345`,
     and an opening balance `abc` → **Check file** lists every problem by line, and
     **nothing is saved**.
3. On a student page → **Add** a second guardian; only the first one is marked *Gets SMS*.

## 6. Exams, marks and report cards

1. Log in as the **teacher** → Dashboard → *My classes* shows 7 East and 7 West
   Mathematics. *Enter End Term marks* opens the grid. Change some scores and press
   **Save marks**. (Pressing Enter moves to the next student.)
   - The teacher can only pick Mathematics. Opening another subject's sheet is refused by the API.
   - The teacher has no Finance menu at all.
2. Log in as **admin** → **Exams & results → End Term**:
   - **Results** tab: ranked per class with a grade per subject, total, mean and position.
     Ties share a position.
   - **Report cards** tab → **Generate report cards** → **Remarks** on a few students →
     **Print** shows the report card.
   - **Publish results** → status turns *Published*, marks lock (try saving a mark as
     the teacher → *"Results are published; marks are locked"*), and every parent gets
     a results SMS (see SMS log).
3. **Setup → School settings → Grading**: the default CBC bands (EE/ME/AE/BE) can be
   edited or replaced by 8-4-4 grades.

## 7. Parent portal (phone + OTP)

1. Log out → **Parent? Log in with your phone** → `0711000001` → **Send code**.
2. Read the 6-digit code in the **backend terminal** or the admin's **SMS log** → enter it.
3. **My children**: Amani and Wanjiru with balances. Open Amani:
   - Paybill instructions with the admission number to copy.
   - **Results**: 2025 *End of Year* and 2026 *End Term* with the change between them.
     *Report card* opens the printable card.
   - **Fee statement** with the same running balance the bursar sees.
4. **Withholding results for fees**: as admin, **School settings → Withhold results if
   balance is over** = `1000` → Save. Refresh the parent's page: results are replaced by
   *"Results are available — clear the fee balance to view"*. Clear the field to undo.

## 8. Security checks (try to break it)

- As the parent, change the URL to another student's id (copy one from the admin's
  student list): `/portal/child/<id>` → **Not found**.
- As the teacher, open `/finance/payments` → *403*, and the API refuses too.
- Without logging in:
  ```bash
  curl -s localhost:4000/api/graphql -H 'content-type: application/json' -d '{"query":"{ students { total } }"}'
  ```
  → `"code":"UNAUTHENTICATED"`.
- Parent login: request a code 4 times quickly → *"Too many codes requested"*. An
  unknown phone number gets the same "code is on its way" message, but no SMS is sent.

## 9. Multi-school (you as the platform owner)

1. Log in as the **platform owner** → **Schools → New school** with its first admin.
2. Log in as that new admin: an empty school. None of Sunrise Academy's students,
   payments or SMS are visible. Each school's data is separated at the database query
   level, not only in the UI.

---

## Automated tests

```bash
cd backend && mix test
```

There are 27 tests covering:
- school data isolation, and that unscoped queries fail;
- staff login and refresh-token rotation, parent OTP (single use, rate limits, unknown numbers);
- invoicing that never double-bills, payments, duplicate references, adjustments, statements, arrears and reminders;
- M-Pesa matching, replayed callbacks, the unmatched queue and the Daraja HTTP endpoints;
- CSV import (valid file, per-line errors, nothing saved on error);
- marks permissions, ranking with ties, publishing and locking, parent visibility and withholding;
- GraphQL authentication and authorisation.

Other checks:

```bash
cd backend && mix credo --strict && mix format --check-formatted
cd frontend && npm run typecheck
```

---

## Before the first paying school

| Item | Why | How |
|---|---|---|
| Daraja production app + **Register URL** | Real Paybill payments flow in | Register the confirmation/validation URLs shown in M-Pesa → Setup & test. They must be **public HTTPS**. |
| Africa's Talking account | Real SMS | Set `AT_USERNAME`, `AT_API_KEY`; register the sender ID (e.g. `SUNRISE`) |
| Leave `MPESA_SIMULATOR` unset in production | Nobody can fake payments | It is off unless the env var is `true` |
| Hosting + daily backups | Losing payment records is fatal | `mix release` on a VPS, Postgres `pg_dump` nightly; test a restore |
| Pilot with one school for a term | Find their quirks | Import their Excel and opening balances, then run fees alongside their old method |

## Not built yet (known gaps)

- **Password reset** for staff. For now an admin can create a new account for the person.
- **M-Pesa STK push** (pay from the portal with a PIN prompt). Paybill C2B works now.
- **Attendance**, timetable, library, transport, payroll (planned for Release 2/3).
- **PDFs** use the browser's *Save as PDF*. There is no server-side PDF generation yet.
- **Bank statement import**, refunds and credit notes. Use adjustments meanwhile.
- **Per-student subject choices** (8-4-4 electives, CBC senior pathways). Every student
  takes all subjects of their grade.
- **SMS credit accounting** per school. Messages are logged, but billing for SMS isn't.
