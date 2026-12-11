# Employee Management — Specification

| | |
|---|---|
| Status | Approved for implementation |
| Version | 1.3 (search and filters) |
| Components | `backend/` (Laravel 12 REST API, PostgreSQL / MySQL) · `frontend/` (Flutter app) |

This spec came first. The code was then written by an AI coding agent (Claude Code) from it.
Every requirement has an ID (`R-x`). The acceptance tests in §9 name the IDs they check.

### Changelog

| Version | Change |
|---|---|
| 1.0 | List all employees and highlight active employees with more than 5 years of service. SQLite. |
| 1.1 | **MySQL** is now the primary database. **CRUD**: add, edit and delete employees from the app (R-17 to R-26). |
| 1.2 | The deployed database is **PostgreSQL on Neon** (cloud). MySQL and SQLite still work through `.env` alone. No code changes. |
| 1.3 | **Search and filters** on the list: text search, status, department and "5+ yrs only" (R-27 to R-33). `meta.total` now means *all* employees; `meta.matched` is the count after filtering. |

---

## 1. Problem statement

HR wants one screen that lists **all employees** and makes the **long-serving, active**
staff stand out at a glance. HR also needs to **maintain** the list: add new joiners,
correct details, mark leavers inactive, and remove records.

## 2. Scope

**In scope**

- A REST API backed by **MySQL** with full CRUD on employees.
- A Flutter client that lists employees, highlights qualifying ones in **green**,
  and lets the user add, edit and delete employees.
- Server-side validation, with errors shown next to the right form field.
- Seed data that shows every branch of the highlight rule.

**Out of scope**

- Authentication and authorization (all API users are trusted in this exercise).
- Pagination (the dataset is small; see §8 for the upgrade path).
- Soft delete or an audit history.

## 3. Domain model

### 3.1 `employees` table

| Column | Type | Rules |
|---|---|---|
| `id` | bigint, PK, auto-increment | |
| `name` | varchar(255) | required |
| `email` | varchar(255) | required, valid email, **unique** |
| `designation` | varchar(255) | required, e.g. "Senior Engineer" |
| `department` | varchar(255) | required, e.g. "Engineering" |
| `joining_date` | date | required, `YYYY-MM-DD` |
| `is_active` | boolean | required, default `true` |
| `created_at`, `updated_at` | timestamps | |

### 3.2 Derived values (computed at request time, never stored)

These depend on *today's date*, so storing them would make them go stale.

| Field | Definition |
|---|---|
| `years_of_service` | Number of **whole** years completed since `joining_date`, as of today. Never negative (a future joining date gives `0`). |
| `is_long_serving_active` | See rule **R-1**. |

## 4. Business rules

**R-1 — Highlight rule.** An employee is *long-serving active* when **both** of these are true:

1. `is_active` is `true`, **and**
2. they have completed **more than 5 years**: today is strictly **after** the 5th anniversary of `joining_date`.

**R-2 — Boundary.** On the exact 5th anniversary the employee has completed 5 years, not *more than* 5,
so they are **not** highlighted. From the next day on, they are.

**R-3 — Leap day.** If someone joined on 29 Feb, their 5th anniversary is 28 Feb of the anniversary
year when that year has no 29 Feb.

**R-4 — Single source of truth.** The **backend** evaluates R-1 and returns the result as
`is_long_serving_active`. The client does not re-implement the rule. This keeps one definition
and avoids clock or timezone drift between devices. The server uses its application timezone (`APP_TIMEZONE`, default UTC).

### Worked examples (today = 2026-12-10)

| Joining date | Active | Years of service | Highlighted | Why |
|---|---|---|---|---|
| 2018-03-01 | yes | 8 | **yes** | active, > 5 years |
| 2021-12-09 | yes | 5 | **yes** | 1 day past the 5th anniversary |
| 2021-12-10 | yes | 5 | no | exactly 5 years (R-2) |
| 2023-06-15 | yes | 3 | no | < 5 years |
| 2015-01-20 | **no** | 11 | no | inactive |

## 5. API contract

Base URL: `http://<host>:8000/api`. All requests and responses are JSON. CORS is open for `api/*`.

| Method | Path | Success | Purpose |
|---|---|---|---|
| GET | `/employees` | 200 | List all (R-5 to R-7) |
| GET | `/employees/{id}` | 200 | One employee (R-8, R-9) |
| POST | `/employees` | **201** | Create (R-17) |
| PUT / PATCH | `/employees/{id}` | 200 | Update (R-18) |
| DELETE | `/employees/{id}` | **204** | Delete (R-19) |

### 5.1 `GET /api/employees` — list all employees

- **R-5**: With no filters, returns **all** employees, ordered by `name` ascending.
- **R-6**: Each item carries the derived fields from §3.2.
- **R-7**: `meta` gives the counts and options the client needs for its summary and filter controls:

| `meta` field | Meaning |
|---|---|
| `total` | number of **all** employees, ignoring filters |
| `matched` | number of employees returned (after filters) |
| `long_serving_active` | how many of the **returned** employees are highlighted |
| `departments` | distinct departments across **all** employees, sorted A–Z (for the department filter) |
| `long_service_threshold_years`, `as_of` | rule parameters |

#### Query parameters: search and filters (v1.3)

All parameters are optional and combine with **AND**.

| Param | Values | Behaviour |
|---|---|---|
| **R-27** `search` | text, max 100 chars | Case-insensitive *contains* match on **name, email, designation or department** (any of them). `%`, `_` are matched literally. Blank = no search. |
| **R-28** `status` | `active` \| `inactive` \| `all` | Filter by `is_active`. `all` or missing = no filter. |
| **R-29** `department` | text | Exact department, case-insensitive. |
| **R-30** `highlighted` | `1` \| `0` | `1` = only long-serving active employees (rule R-1, evaluated by the **same** model method that sets `is_long_serving_active`). `0` or missing = no filter. |

- **R-31**: Invalid values (e.g. `status=foo`, `search` over 100 chars) → `422` (same shape as §5.6).

Example: `GET /api/employees?search=eng&status=active&highlighted=1`

`200 OK`

```json
{
  "data": [
    {
      "id": 1,
      "name": "Aarav Sharma",
      "email": "aarav.sharma@zylu.example",
      "designation": "Engineering Manager",
      "department": "Engineering",
      "joining_date": "2017-04-03",
      "is_active": true,
      "years_of_service": 9,
      "is_long_serving_active": true
    }
  ],
  "meta": {
    "total": 15,
    "matched": 15,
    "long_serving_active": 6,
    "departments": ["Engineering", "Finance", "HR", "Product", "Sales"],
    "long_service_threshold_years": 5,
    "as_of": "2026-12-10"
  }
}
```

### 5.2 `GET /api/employees/{id}` — single employee

- **R-8**: `200` with `{ "data": { ...same shape as one list item... } }`.
- **R-9**: Unknown id → `404` with a JSON body. This applies to GET, PUT, PATCH and DELETE.

### 5.3 `POST /api/employees` — create

- **R-17**: The request body has the stored fields from §3.1 (no `id`, no derived fields):

```json
{
  "name": "Riya Sen",
  "email": "riya.sen@zylu.example",
  "designation": "QA Engineer",
  "department": "Engineering",
  "joining_date": "2020-01-15",
  "is_active": true
}
```

  The response is `201 Created` with `{ "data": { ...employee incl. derived fields... } }`.

### 5.4 `PUT|PATCH /api/employees/{id}` — update

- **R-18**: `PUT` replaces all fields, and all fields are required. `PATCH` updates only the
  fields that are sent. The response is `200` with the updated employee, and the derived fields are recalculated.

### 5.5 `DELETE /api/employees/{id}` — delete

- **R-19**: Permanently deletes the employee. The response is `204 No Content`.

### 5.6 Validation (create and update)

- **R-20**: Rules:

| Field | Rule |
|---|---|
| `name`, `designation`, `department` | required, string, trimmed, 1–255 chars |
| `email` | required, valid email, max 255, unique among employees (on update, ignoring the employee itself) |
| `joining_date` | required, `YYYY-MM-DD`, a real calendar date, not before 1950-01-01 |
| `is_active` | required, boolean |

- **R-21**: When validation fails, the response is `422` in Laravel's standard error shape:

```json
{
  "message": "The email has already been taken.",
  "errors": { "email": ["The email has already been taken."] }
}
```

## 6. Client (Flutter) behaviour

### 6.1 List screen

| ID | Requirement |
|---|---|
| **R-10** | On launch, fetch `GET /api/employees` and show every employee in a scrollable list: name, designation, department, joining date, years of service and an Active/Inactive status. |
| **R-11** | Rows where `is_long_serving_active == true` have a **green** background and a green accent border. |
| **R-12** | Colour is not the only signal (accessibility): highlighted rows also show a "5+ yrs" badge with an icon, and a legend explains the green colour. |
| **R-13** | A summary header shows the total employee count and the highlighted count, taken from `meta`. |
| **R-14** | Loading state: progress indicator. Error state: readable message + **Retry** button. Empty state: "No employees found". |
| **R-15** | Pull-to-refresh and a refresh action reload the data. |
| **R-16** | The API base URL can be set at build time with `--dart-define=API_BASE_URL=...`. The default is `http://127.0.0.1:8000/api`. |

### 6.2 Search and filters (v1.3)

| ID | Requirement |
|---|---|
| **R-32** | Above the list, a **search box** ("Search name, email, role, department") with a clear (×) button. Typing re-queries the API **300 ms after the user stops typing** (debounce), not on every keystroke. |
| **R-33** | **Filter chips** under the search box: Status (**All / Active / Inactive**, single choice), **5+ yrs only** (toggle), and **Department** (a chip that opens a choice of `meta.departments`, plus "All departments"). Changing a filter re-queries immediately. |
| **R-34** | The search box and chips stay visible and keep focus while results reload. The previous results stay on screen with a thin progress bar instead of a full-screen spinner. |
| **R-35** | When filters are active, the summary reads "Showing *matched* of *total* · *n* highlighted". When no employee matches: "No employees match your search" with a **Clear filters** button that resets everything. |
| **R-36** | After add / edit / delete, the list reloads **with the current filters kept**. |

### 6.3 Add / edit / delete

| ID | Requirement |
|---|---|
| **R-22** | An **Add employee** floating button opens an empty form. Tapping a row opens the same form, filled in, for editing. |
| **R-23** | The form has fields for name, email, designation and department (text), joining date (date picker, `YYYY-MM-DD`) and an **Active** switch (default on). The client checks for required fields and email format before sending. |
| **R-24** | **Save** sends POST (new) or PUT (edit). While saving, the button is disabled and shows progress. Server `422` errors appear under the matching fields. Other errors appear in a snackbar, and the form stays open with the user's input kept. |
| **R-25** | In edit mode, a **Delete** action asks for confirmation ("Delete <name>?") before sending DELETE. Cancel does nothing. |
| **R-26** | After a successful create, update or delete, the form closes, the list reloads (so highlight and counts are recalculated by the server), and a snackbar confirms the action. |

## 7. Database

- **PostgreSQL** (managed, on Neon) is the deployed database: `DB_CONNECTION=pgsql` with one `DB_URL`
  connection string (`sslmode=require`). The connection string is a secret: it lives only in `.env`, never in git.
  Use Neon's **direct** endpoint, not the `-pooler` one. The pooled endpoint can break the multi-statement migration transaction.
- **MySQL 8** works through `.env` alone (`DB_CONNECTION=mysql`). `migrate --force` creates the database if it is missing.
- The schema is created by migrations only (`php artisan migrate`). No hand-written SQL, and no SQL specific to one database.
- Tests run against **SQLite in memory**, so they are fast and don't touch your data. The schema is portable.
- You can still switch to SQLite through `.env` alone, for setups without MySQL.

## 8. Non-functional

- **Demo data**: the seeder sets joining dates *relative to today*, so the demo always shows each case in §4.
  It seeds **only an empty table**, so restarting the backend never brings back deleted employees or overwrites edits.
- **Testability**: R-1 is evaluated against an `as of` date that can be injected, and tests freeze time.
- **Test isolation**: backend tests must use in-memory SQLite. They must refuse to run if the configuration points anywhere else.
- **Client architecture**: feature-first, with layers inside each feature: domain (pure Dart, repository interface), then data (API and JSON),
  then presentation (Riverpod providers and widgets). The UI depends only on the repository interface, so widget tests use a fake.
- **Upgrade path**: once the dataset grows, add `?page=` pagination via Laravel's `paginate()`. The resource shape stays the same.

## 9. Acceptance criteria → tests

| Criterion | Requirement | Test |
|---|---|---|
| Active, joined > 5 years ago → highlighted | R-1 | `backend/tests/Unit/EmployeeLongServiceRuleTest.php` |
| Exactly 5 years → not highlighted; 5 years + 1 day → highlighted | R-2 | same |
| Leap-day joiner | R-3 | same |
| Inactive veteran → not highlighted | R-1 | same |
| Future joining date → 0 years, not highlighted | §3.2 | same |
| List returns all employees sorted by name, with derived fields and meta | R-5, R-6, R-7 | `backend/tests/Feature/EmployeeApiTest.php` |
| Show returns one employee / 404 for an unknown id | R-8, R-9 | same |
| Create returns 201 with derived fields, and the row is stored | R-17 | `backend/tests/Feature/EmployeeCrudTest.php` |
| PUT replaces, PATCH changes only some fields, highlight recalculated | R-18 | same |
| Delete returns 204, the row is gone, unknown id → 404 | R-19, R-9 | same |
| Missing or invalid fields → 422 with errors for each field; duplicate email rejected; own email allowed on update | R-20, R-21 | same |
| Seeder does not reseed a table that already has rows | §8 | same |
| JSON parsing of the API contract; create / update / delete requests | R-4, R-17 to R-19 | `frontend/test/features/employees/data/api_employee_repository_test.dart`, `frontend/test/core/network/api_client_test.dart` |
| Highlighted row is green with a badge; other rows are not | R-11, R-12 | `frontend/test/features/employees/presentation/employee_list_screen_test.dart` |
| Summary counts, error + Retry, empty state, refresh | R-13 to R-15 | same |
| Search matches name/email/designation/department, case-insensitive, `%`/`_` literal | R-27 | `backend/tests/Feature/EmployeeFilterTest.php` |
| Status, department and highlighted filters, combined with AND; meta counts | R-28 to R-30, R-7 | same |
| Invalid filter values → 422 | R-31 | same |
| Filter → query-string mapping | R-27 to R-30 | `frontend/test/features/employees/data/api_employee_repository_test.dart`, `frontend/test/core/network/api_client_test.dart` |
| Debounced search, chips re-query, "Showing x of y", empty state + Clear filters | R-32 to R-35 | `frontend/test/features/employees/presentation/employee_filter_bar_test.dart` |
| Add flow: FAB → form → POST → list reloads | R-22, R-23, R-24, R-26 | `frontend/test/features/employees/presentation/employee_form_screen_test.dart` |
| Client validation and server 422 errors shown under the fields | R-23, R-24 | same |
| Edit flow (PUT) and delete with confirmation | R-22, R-25, R-26 | same |
