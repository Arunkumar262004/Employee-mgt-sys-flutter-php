# Zylu — Employee Management (Laravel + Flutter + PostgreSQL/MySQL)

An app for managing employees: list, add, edit and delete them. Employees who are **active** and
have completed **more than 5 years** are **highlighted in green**.

| Folder | What |
|---|---|
| [`SPEC.md`](SPEC.md) | The specification: rules, API contract, UI behaviour and acceptance criteria. Written first; the code follows it. |
| [`backend/`](backend) | Laravel 12 REST API (full CRUD, search/filters). **SQLite** by default (no setup); **PostgreSQL** (e.g. Neon) or **MySQL 8** through `.env` |
| [`frontend/`](frontend) | Flutter app (Android, Web, Windows) |

## How to run

You need **two terminals**: one for the backend (the API) and one for the Flutter app.
Start the backend first, because the app loads its data from it.

### Step 0: Prerequisites

| Tool | Version | Check with |
|---|---|---|
| PHP | 8.2 or newer, with the `pdo_sqlite`, `sqlite3`, `mbstring`, `openssl`, `fileinfo`, `curl` extensions (plus `pdo_pgsql` or `pdo_mysql` if you use PostgreSQL or MySQL) | `php -v` and `php -m` |
| Composer | 2.x | `composer -V` |
| Flutter | 3.x (Dart 3) | `flutter --version` |
| Git | any | `git --version` |

You don't need a database server. The backend uses **SQLite** by default, which is just a file.

```bash
git clone https://github.com/Arunkumar262004/Employee-mgt-sys-flutter-php.git
cd Employee-mgt-sys-flutter-php
```

### Step 1: Run the backend (Laravel API)

In **terminal 1**:

```bash
cd backend

# 1. Install PHP dependencies
composer install

# 2. Create your local config from the template
cp .env.example .env            # Windows (cmd / PowerShell): copy .env.example .env

# 3. Generate the app key, create the database and table, load 15 demo employees
composer run setup

# 4. Start the API on port 8000
php artisan serve --host=0.0.0.0 --port=8000
```

**Check it works:** open <http://127.0.0.1:8000/api/employees> in a browser.
You should see JSON with 15 employees, and `"long_serving_active": 6` in `meta`.
Leave this terminal running.

<details>
<summary><b>Use PostgreSQL (e.g. Neon) or MySQL instead of SQLite</b></summary>

Edit `backend/.env` **before** step 3. Comment out `DB_CONNECTION=sqlite`, then uncomment and fill in one option:

```ini
# PostgreSQL / Neon. Use the DIRECT host (no "-pooler" in the name)
DB_CONNECTION=pgsql
DB_URL="postgresql://USER:PASSWORD@HOST/DBNAME?sslmode=require"

# or MySQL 8. The database is created automatically if it is missing
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=zylu_employees
DB_USERNAME=root
DB_PASSWORD=your-password
```

Then run `composer run setup` and `php artisan serve --host=0.0.0.0 --port=8000` as above.
</details>

Useful backend commands:

| Command | What it does |
|---|---|
| `php artisan test` | Runs the 42 backend tests. They always use in-memory SQLite and never touch your database. |
| `composer run setup` | Safe to run again: it never deletes data, and it adds demo data only if the table is empty. |
| `php artisan migrate:fresh --seed` | **Deletes all employees** and reloads the demo data. |
| `powershell -ExecutionPolicy Bypass -File .\start-backend.ps1` | Windows shortcut. It installs portable PHP 8.3 if missing, then runs setup and the tests, then starts the server. |

### Step 2: Run the frontend (Flutter app)

In **terminal 2**, from the repository root:

```bash
cd frontend

# 1. Install Dart/Flutter packages
flutter pub get

# 2. See which devices are available
flutter devices
```

Then run on **one** of these:

| Where | Command | Notes |
|---|---|---|
| **Chrome** (simplest) | `flutter run -d chrome` | Calls the API at `http://127.0.0.1:8000/api`. |
| **Windows desktop** | `flutter run -d windows` | Needs Visual Studio with the "Desktop development with C++" workload. |
| **Android emulator** | `flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8000/api` | `10.0.2.2` is how the emulator reaches your PC. Use your emulator's id from `flutter devices`. |
| **Android phone, USB** (recommended for phones) | `adb reverse tcp:8000 tcp:8000` then `flutter run -d <phone-id>` | Turn on USB debugging on the phone. `adb reverse` sends the phone's port 8000 to your PC, so Wi-Fi and firewall don't matter. Run `adb reverse` again after reconnecting the cable. |
| **Android phone, Wi-Fi** | `flutter run -d <phone-id> --dart-define=API_BASE_URL=http://<your-PC-IP>:8000/api` | The phone must be on the **same Wi-Fi** as the PC (not mobile data). Find your PC's IP with `ipconfig` (Windows) or `ip addr` (Linux/macOS), and allow port 8000 through the firewall. |

To build an installable Android APK:

```bash
flutter build apk --release                    # add --dart-define=API_BASE_URL=... if needed (see table above)
# output: frontend/build/app/outputs/flutter-apk/app-release.apk
flutter install -d <phone-id> --release        # or copy the APK to the phone
```

Useful frontend commands:

| Command | What it does |
|---|---|
| `flutter test` | Runs the 32 Flutter tests (no backend needed; they use a fake repository). |
| `flutter analyze` | Static analysis / lint. |

### Troubleshooting

| Symptom | Fix |
|---|---|
| `'php' is not recognized` | PHP is not installed or not on your PATH. Install PHP 8.2+ (or use `start-backend.ps1` on Windows) and open a **new** terminal. |
| `could not find driver` | Turn on the PHP extension for your database in `php.ini`: `pdo_sqlite`, `pdo_pgsql` or `pdo_mysql`. |
| App shows **"Could not reach the server…"** or **"took too long to respond"** | The backend isn't running, or the device can't reach it. Check that terminal 1 is running and that the API URL matches your device (table in step 2). Phones: use USB plus `adb reverse`, or make sure the phone is on the same Wi-Fi, not mobile data. |
| App shows **"HTTP 500"** | Look at the error in the backend terminal or in `backend/storage/logs/laravel.log`. It's usually a wrong database login in `.env`. |
| `Access denied for user` (MySQL) | Fix `DB_USERNAME` / `DB_PASSWORD` in `backend/.env`. |
| Neon migration fails with `current transaction is aborted` | Use Neon's **direct** host in `DB_URL`, not the `-pooler` one. |
| Port 8000 already in use | Another server is already running, so stop it. Or use `--port=8001` and set `API_BASE_URL` to that port. |


## Deploy to Render

The repo deploys as **two Render services**. Each one uses a different **root directory**:

| Service | Render type | Root directory | Build | Start / publish |
|---|---|---|---|---|
| `zylu-employee-api` (Laravel) | Web Service, runtime **Docker** | `backend` | `backend/Dockerfile` | Apache on `$PORT`. On start it runs `migrate` and `db:seed` (seeds only an empty table). Health check: `/up` |
| `zylu-employee-app` (Flutter) | **Static Site** | `frontend` | `bash scripts/render_build.sh` (installs Flutter 3.47.7, runs `flutter build web`) | Publish directory: `build/web` |

Both services are defined in [`render.yaml`](render.yaml) (a Render "Blueprint").

### Option A: Blueprint (one step)

1. Push the repo to GitHub.
2. In Render, go to **New → Blueprint**, pick the repository, and Render reads `render.yaml`.
3. Render asks for the secret values:

   | Variable | Service | Value |
   |---|---|---|
   | `APP_KEY` | API | Run `php artisan key:generate --show` locally and paste the output (`base64:...`). |
   | `DB_URL` | API | Your PostgreSQL connection string, e.g. Neon's **direct** host (no `-pooler`) with `?sslmode=require`. |
   | `API_BASE_URL` | App | The API's public URL + `/api`, e.g. `https://zylu-employee-api.onrender.com/api`. |

4. Deploy. The API comes up first, with its tables created and demo data loaded. Then open the static site's URL.

The API URL only exists after the first deploy, so on the first run `API_BASE_URL` may need a guess. If the name you chose is
taken, Render adds a suffix to the URL. In that case set `API_BASE_URL` to the real URL, then use **Manual Deploy → Clear build cache & deploy** on the static site.
The value is baked into the app at build time, so changing it always needs a rebuild.

### Option B: create the two services by hand

**Backend:** New → **Web Service** → your repo
- Root Directory: `backend`
- Runtime / Language: **Docker** (Render finds `backend/Dockerfile`)
- Health Check Path: `/up`
- Environment: `APP_KEY`, `DB_URL`, `DB_CONNECTION=pgsql`, `APP_ENV=production`, `APP_DEBUG=false`, `LOG_CHANNEL=stderr`

**Frontend:** New → **Static Site** → your repo
- Root Directory: `frontend`
- Build Command: `bash scripts/render_build.sh`
- Publish Directory: `build/web`
- Environment: `API_BASE_URL=https://<your-api>.onrender.com/api`

Notes:
- **CORS** is already open for `api/*`, so the static site can call the API on its own domain.
- **Free plan:** the API sleeps when idle, so the first request after a pause can take about 30–60 s. The app shows a "took too long" message with **Retry**.
- **Database:** Render's file system is temporary, so use PostgreSQL (Neon or Render Postgres), not SQLite, in production.

## Using the app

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

### Testing the API with Postman

[`postman/Zylu-Employee-API.postman_collection.json`](postman/Zylu-Employee-API.postman_collection.json) has every
endpoint, with test scripts on each request.

1. In Postman: **Import** → select the file.
2. The `baseUrl` collection variable points to the live Render API
   (`https://employee-mgt-sys-flutter-php.onrender.com/api`). For a local backend, change it to
   `http://127.0.0.1:8000/api`.
3. Right-click the collection → **Run collection**.

| Folder | What it checks |
|---|---|
| Health | `/up` returns 200 |
| List & filters | list + `meta`, sort order, the highlight rule on every row, each filter, combined filters, `422` for a bad filter |
| CRUD (run in order) | create (201, highlighted) → get → PUT (inactive → not highlighted) → PATCH → delete (204) → get again (404) |
| Validation errors | `422` for an empty or invalid body, `404` for an unknown id |

The CRUD folder uses a unique email on each run and deletes its employee at the end, so it leaves the data as it was.
On Render's free plan the first request after a quiet period can take up to a minute while the API wakes up.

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
