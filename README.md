# Zylu — Employee Management (Laravel + Flutter + PostgreSQL/MySQL)

An app for managing employees: list, add, edit and delete them. Employees who are **active** and
have completed **more than 5 years** are **highlighted in green**.

| Folder | What |
|---|---|
| [`SPEC.md`](SPEC.md) | The specification: rules, API contract, UI behaviour and acceptance criteria. Written first; the code follows it. |
| [`backend/`](backend) | Laravel 12 REST API (full CRUD), **PostgreSQL** (Neon cloud) or **MySQL 8** |
| [`frontend/`](frontend) | Flutter app (Android, Web, Windows) |

## Prerequisites

- PHP 8.2+ with the `pdo_pgsql` (or `pdo_mysql`), `mbstring`, `openssl`, `fileinfo` and `curl` extensions.
  The tests use SQLite in memory, so they also need `pdo_sqlite`.
- Composer 2
- A database: PostgreSQL (for example, a free [Neon](https://neon.tech) project) or MySQL 8
- Flutter 3.x (Dart 3)

## 1. Run the backend

```bash
cd backend
composer install
cp .env.example .env          # Windows: copy .env.example .env
#   -> edit .env, then pick ONE:
#      PostgreSQL/Neon: DB_CONNECTION=pgsql and DB_URL="postgresql://USER:PASSWORD@HOST/DB?sslmode=require"
#                       (use Neon's direct host, not the "-pooler" one)
#      MySQL:           DB_CONNECTION=mysql plus DB_USERNAME / DB_PASSWORD
composer run setup            # generates the app key, migrates, seeds demo data
php artisan serve --host=0.0.0.0 --port=8000
```

Then open <http://127.0.0.1:8000/api/employees>. It returns 15 demo employees, 6 of them highlighted.

- `composer run setup` is safe to run again. It never wipes data, and it seeds demo data only into an empty table.
- To start over with fresh demo data: `php artisan migrate:fresh --seed`.
- **Windows shortcut:** `powershell -ExecutionPolicy Bypass -File .\start-backend.ps1` runs setup and the tests, then the server.
  It also installs portable PHP 8.3 if PHP is missing.
- No MySQL? Set `DB_CONNECTION=sqlite` in `.env` (see the comment there).

**Run the backend tests:** `php artisan test` (42 tests). They always use in-memory SQLite and never touch your real database.
`phpunit.xml` forces this, and the test base class refuses to run otherwise.

## 2. Run the Flutter app

```bash
cd frontend
flutter pub get
flutter run -d chrome                                                    # web / desktop: uses http://127.0.0.1:8000/api
flutter run -d <android-id> --dart-define=API_BASE_URL=http://10.0.2.2:8000/api       # Android emulator
flutter run -d <phone-id>   --dart-define=API_BASE_URL=http://<PC-LAN-IP>:8000/api    # real phone on the same Wi-Fi
```

**Easiest for a real phone: USB.** Connect the phone with USB debugging on and run `adb reverse tcp:8000 tcp:8000`.
Then `flutter run` with no `--dart-define`. The phone's `127.0.0.1:8000` is tunnelled to the PC, so Wi-Fi and firewall don't matter.

Over Wi-Fi instead, the backend must be started with `--host=0.0.0.0`, and the phone must be on the same Wi-Fi as the PC.
If the phone can't connect, allow port 8000 through the PC firewall.

**Run the Flutter tests:** `flutter test` (32 tests) · **Lint:** `flutter analyze`

### Using the app

- **List:** all employees. Green rows with a "5+ yrs" badge are active employees with more than 5 years of service.
- **Search:** type in the search box to match name, email, designation or department. Results update shortly after you stop typing.
- **Filter:** use the chips for **All / Active / Inactive**, **5+ yrs only** and **Department**. They combine, and the
  summary shows "Showing *x* of *y*". If nothing matches, **Clear filters** resets everything.
- **Add:** tap the **Add employee** button, fill in the form (pick the joining date, toggle **Active**), then tap **Add employee**.
- **Edit:** tap any row, change the fields, then tap **Save changes**.
- **Delete:** open a row, tap the bin icon, then confirm.
- After each change the list reloads, so the green highlight and the counts stay correct.
  Validation errors from the server (for example, a duplicate email) appear under the field they belong to.

## API

| Method | Path | Success | Notes |
|---|---|---|---|
| GET | `/api/employees` | 200 | sorted by name, plus `meta` (`total`, `matched`, `long_serving_active`, `departments`, …). Optional filters: `search`, `status=active\|inactive`, `department`, `highlighted=1` |
| GET | `/api/employees/{id}` | 200 | `404` JSON if not found |
| POST | `/api/employees` | 201 | body: `name, email, designation, department, joining_date (YYYY-MM-DD), is_active` |
| PUT / PATCH | `/api/employees/{id}` | 200 | PUT = all fields, PATCH = only the fields sent |
| DELETE | `/api/employees/{id}` | 204 | |

Invalid input returns `422` with `{ "message": ..., "errors": { "<field>": ["..."] } }`.

Each employee in a response includes `years_of_service` and `is_long_serving_active`. Both are computed on the server
from `joining_date` and `is_active`, so the rule lives in one place:
[`Employee::isLongServingActive()`](backend/app/Models/Employee.php).

```bash
curl -X POST http://127.0.0.1:8000/api/employees -H "Content-Type: application/json" -H "Accept: application/json" \
  -d '{"name":"Riya Sen","email":"riya.sen@zylu.example","designation":"QA Engineer","department":"Engineering","joining_date":"2020-01-15","is_active":true}'
```

## The highlight rule

`is_active` **and** today is strictly after the 5th anniversary of `joining_date`.

- On the exact 5th anniversary, the employee is **not** highlighted. From the next day, they are.
- An employee who joined on 29 Feb has their anniversary on 28 Feb in non-leap years.
- Highlighted rows have a green background and a green left border. They also show a "5+ yrs" badge, so colour is not the only cue.

## Project structure

```
backend/
  app/Models/Employee.php                   # domain rule (yearsOfService, isLongServingActive)
  app/Http/Controllers/Api/EmployeeController.php   # index/show/store/update/destroy
  app/Http/Requests/EmployeeRequest.php     # create/update validation (SPEC §5.6)
  app/Http/Requests/EmployeeIndexRequest.php # search/filter params (SPEC R-27 to R-31)
  app/Http/Resources/EmployeeResource.php   # JSON shape from SPEC §5
  database/migrations/…create_employees_table.php
  database/seeders/DatabaseSeeder.php       # demo data; seeds only an empty table
  tests/Unit/EmployeeLongServiceRuleTest.php
  tests/Feature/EmployeeApiTest.php · EmployeeCrudTest.php · EmployeeFilterTest.php
frontend/lib/
  main.dart · app.dart                      # ProviderScope + MaterialApp
  core/
    config/app_config.dart                  # API_BASE_URL (--dart-define)
    network/api_client.dart                 # HTTP + JSON + timeout; maps 404/422/5xx to exceptions
    network/api_exception.dart
  features/employees/
    domain/                                 # pure Dart, no Flutter, no HTTP
      employee.dart · employee_filter.dart · employee_page.dart
      employee_repository.dart              # interface the UI depends on
    data/
      employee_json.dart                    # the only code that knows the API's JSON
      api_employee_repository.dart          # EmployeeRepository backed by the Laravel API
    presentation/
      employee_providers.dart               # Riverpod: repository, filter notifier, list, actions
      screens/employee_list_screen.dart     # loading / error / empty / list
      screens/employee_form_screen.dart     # add / edit / delete
      widgets/employee_filter_bar.dart      # debounced search + filter chips
      widgets/employee_tile.dart · employee_summary_header.dart
```

### Flutter architecture

The app is organised **feature-first**, with **layers inside each feature**, and uses **Riverpod** for state and dependency injection:

```
UI widgets ──watch──▶ Riverpod providers ──▶ EmployeeRepository (interface, domain)
                                                    ▲ implemented by
                                     ApiEmployeeRepository (data) ──▶ ApiClient (core) ──▶ Laravel API
```

- **Domain** is plain Dart, so it's easy to test and has no knowledge of HTTP or Flutter.
- **Data** is the only layer that knows URLs and JSON. If the API changes, only `employee_json.dart` changes.
- **Presentation** holds the state:
  - `employeeFilterProvider` holds the filters.
  - `employeesProvider` re-fetches automatically when the filters change, and keeps showing the old list while it loads.
  - `EmployeeActions` handles create, update and delete, then refreshes the list with the filters kept.
  - Short-lived UI state (form fields, the search debounce timer) stays inside its widget.
- **Testing:** widget tests swap the repository for an in-memory fake (`employeeRepositoryProvider.overrideWithValue`).
  The HTTP layer is tested separately with a mocked HTTP client.

## How AI was used (spec-driven workflow)

1. **Spec first.** I worked with Claude Code to write [`SPEC.md`](SPEC.md) before any code:
   - the data model and the exact meaning of "more than 5 years", including edge cases
   - the API contract
   - the UI requirements
   - the acceptance-criteria table that maps each requirement to a test
2. **The spec changes before the code.** Moving to MySQL and adding CRUD went into the spec first, as v1.1 (R-17 to R-26: endpoints,
   validation rules, form behaviour, delete confirmation, seeder safety). Then the code followed.
3. **Implementation from the spec.** The agent wrote the backend and frontend. Code comments name the spec IDs they implement.
4. **Verification.** Each acceptance criterion has an automated test: 42 backend and 32 Flutter. The tests and safety checks caught real problems in the generated code:
   - a `setState` closure returned a Future
   - the tap ripple was hidden behind the green row background
   - setup used `migrate:fresh`, which would have wiped user data on every restart
   - once `.env` had a cloud `DB_URL`, it would have overridden the test database settings.
     The tests' database reset would then have run against the real database.
     An agent permission check blocked that run. `phpunit.xml` now forces in-memory SQLite, and a guard refuses to run otherwise.
   - the filter chips scrolled off-screen on narrow phones, so they now wrap onto a second line
5. **Refactoring when the design no longer fits.** With search and filters, the screen's state outgrew `setState`, so
   the Flutter app was restructured into the feature-first / Riverpod architecture above. The tests were rewritten against the repository interface.
6. **Design decisions I reviewed:**
   - The rule is computed on the server, never stored. Stored values would go stale as time passes.
   - The "5+ yrs only" filter reuses the same model method, so the filter can never disagree with the green rows.
   - Search runs on the server, ignores case, and treats `%` and `_` literally. It works the same on PostgreSQL, MySQL and SQLite.
   - Tests freeze the date, so they don't break over time.
