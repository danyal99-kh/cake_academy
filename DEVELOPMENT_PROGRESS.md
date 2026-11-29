# DEVELOPMENT_PROGRESS

NOTE: all code so far was written without a Flutter SDK, so analyze/format/tests
have NOT been run. Requires Flutter >= 3.27 (CardThemeData, Color.withValues).

## Phase 1 - Foundation (written, unverified)
Theme, RTL, responsive utils, config, failures, formatters, validators,
shared widgets, router skeleton.

## Phase 2 - Public website (written, unverified)
Domain: Course, CourseSession, CourseOverview (availability logic),
CourseFilter (search/type/level/category/sort), CourseRepository + Mock.
Pages: / (9 sections), /courses, /courses/:slug (gallery, sessions, CTA),
/about, /contact. Shared: PublicScaffold (header/drawer/footer), Jalali dates.
Course CTA currently goes to /login?redirect=... (auth comes in Phase 3).
Placeholders to replace: AcademyInfo (phone/telegram/address/instructor),
hero/about/instructor/course photos in assets/images.

## Phase 3 - Authentication (written, unverified)
AuthenticationRepository abstraction + MockAuthenticationRepository (salted
iterated SHA-256 hashes, SharedPreferences, session = user id only; NOT
production security). AuthController (AsyncNotifier), router guards
(auth_guard.dart: login redirect with target preserved, role areas, /loading
during session restore, open-redirect protection), login/register pages with
Persian validation, role-aware header/drawer, logout.
Mock demo accounts (mock mode only): admin 09000000001 / Admin12345,
student 09000000002 / Student12345.
Course CTA -> /courses/:slug/enroll (guarded; real page in Phase 4).

## Phase 4 - Student area + enrollment flow (written, unverified)
Shared MockDatabase (core/mock): courses, base sessions, enrollments (persisted
in SharedPreferences), settings. Seat usage is DERIVED = seeded reservations +
active enrollments; expiry evaluated lazily with an injectable clock
(clockProvider). Rules implemented: 6h reservation, report -> PENDING_REVIEW
(never approves), 24h review timeout, reject/expire release capacity, approve
keeps seat, duplicate prevention, capacity never negative, unique tracking
codes (CK-XXXXXX), ownership checks. approve()/reject() exist on MockDatabase
for the admin repository (Phase 5).
Pages: /courses/:slug/enroll, /student/enrollments/:id/success (exact Persian
heading/message, copy card/code/Telegram message, open Telegram, report
payment with confirm dialog, live countdown), /student/dashboard,
/student/enrollments (status filters), /student/enrollments/:id (timeline),
/student/profile (edit name/mobile, unique mobile). AuthenticationRepository
gained updateProfile. SettingsRepository + AcademySettings added (payment info
is PLACEHOLDER; page warns while card is all zeros).
Note: StudentRepository from the master prompt is covered by
EnrollmentRepository + AuthenticationRepository.updateProfile; add a thin
facade in Phase 6 if you want the exact name.

## Phase 5 - Admin panel (written, unverified)
AdminRepository + MockAdminRepository on the shared MockDatabase. Mobile-first
AdminShell (bottom NavigationBar on phones, NavigationRail on tablet, extended
rail on desktop; pending-review badge). Pages: /admin/dashboard (stats, alerts,
recent activity, pull-to-refresh), /admin/courses (filters, publish/unpublish,
archive with confirm - courses are never deleted), create/edit course form,
/admin/sessions (capacity bar, open/close switch, bottom-sheet form with
multiple meeting dates/times, capacity can't go below current reservations),
/admin/enrollments (search + status filters, ?status= deep link),
/admin/enrollments/:id (approve/reject confirm dialogs, Telegram-channel
reminder on approval, copy code/mobile, open Telegram by phone, timeline),
/admin/settings (all fields; payment settings feed the student payment page).
Limitations: course/session edits live in memory (reset on reload); enrollments
and settings persist. Dates use the Material (Gregorian) picker but are shown in
Jalali. Cover image = URL/asset path text (no upload). Client guards are UX only.

## Phase 6 - Remote API readiness (written, unverified)
core/network: createApiDio (timeouts, cookie credentials on web via conditional
adapter, CsrfInterceptor with one retry, ServerTimeInterceptor -> ServerClock),
error_mapper (DioException -> Persian AppFailure; 409 duplicate/capacity),
api_mappers (snake_case JSON <-> domain). Remote repositories for auth, courses,
enrollments, settings and admin; StudentRepository facade
(DelegatingStudentRepository) now used for profile edit, own enrollments and
report-payment. All providers switch by AppConfig (mock default; remote via
--dart-define=APP_ENV=remote --dart-define=API_BASE_URL=...). clockProvider uses
the server clock in remote mode. No tokens in SharedPreferences (cookie session).
docs/API_CONTRACT.md documents endpoints, payloads, errors, CORS/CSRF and the
backend rules (transactions + row locking). Tests use a fake HTTP adapter.
NOT verified against a real backend.

Next: Phase 7 (run analyze/tests, fix everything, broaden tests: responsive
overflow, RTL, a11y; replace placeholder content; final report).


## Verification log
### Run 1 (user machine, after Phase 6): `flutter analyze` -> 27 issues, tests blocked
Causes found and fixed:
- mock_database.dart: half-merged old and new admin code (duplicate
  `_settingsKey`, `_loadSettings`, `saveCourse`, `saveSession`, void result
  use). Old isNew/saveSettings/setSessionRegistration/courseById code removed;
  MockSettingsRepository now calls `updateSettings`.
- launcher.dart: duplicate `openTelegramByPhone`; academy_settings.dart: duplicate
  `toJson`/`fromJson`.
- Stale files deleted: presentation/admin_shell.dart (undefined
  `adminStatsProvider`), widgets/session_form_sheet.dart (deprecated API,
  undefined `isNew`), widgets/admin_widgets.dart.
- error_mapper.dart: non-exhaustive DioExceptionType switch (newer dio has
  `transformTimeout`) -> rewritten without a switch.
- Lints: braces for wrapped one-line ifs, unused `gap` parameter, const
  declarations.
- pubspec.yaml: Vazirmatn declaration commented out (missing font files broke
  `flutter test`); `tool/install_vazirmatn.sh` downloads them and enables it.
STATUS: fixes were made by reading the analyzer output; analyze/tests have NOT
been re-run since. Run 2 results: (pending)


## Feature: images from the phone gallery (written, unverified)
Every site image is now chosen from the device gallery by the admin (image_picker,
downscaled to 1280px / quality 78) and uploaded: course cover + gallery (course
form), and the 4 site images (hero, academy intro, instructor, workshop) in
Settings. Stored value is a reference string (asset path / https URL /
`mock-upload://id`). AppImage resolves all three. Mock mode keeps images in
browser storage (small quota); remote mode POSTs multipart to
`admin/uploads/images/` (see docs/API_CONTRACT.md for the server requirements).
Content validation by magic bytes (JPEG/PNG/WebP, max 5 MB, SVG rejected).
New dependency: image_picker. New tests: test/media/media_test.dart,
test/features/admin_images_flow_test.dart.
Run `flutter pub get` again before analyze/test.

## Backend Implementation (Django + PostgreSQL)
Completed phases:
- Phase 1-9 implemented in `backend/`.
- PostgreSQL models, migrations, seed command.
- Auth with sessions/CSRF, role permissions, throttling.
- Public courses/settings.
- Enrollment engine with transactions, row locking, capacity, duplicates, expiration, payment reporting, approval/rejection.
- Admin dashboard/courses/sessions/enrollments/settings.
- Secure image uploads.
- Celery beat task for expiration + lazy checks.
- Automated tests: 26 passed (auth, courses, enrollments, concurrency, security).

Verification:
- `python manage.py check` -> no issues
- `python manage.py makemigrations --check --dry-run` -> no changes
- `python manage.py migrate` -> success
- `pytest` -> 26 passed, 1 warning (concurrency teardown)
- `flutter analyze` -> no issues
- `flutter test` -> 111 passed, 11 failed (pre-existing layout overflow in mock widget tests, not backend-related)

Frontend connection:
```
flutter run -d chrome --dart-define=APP_ENV=remote --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1/
```
