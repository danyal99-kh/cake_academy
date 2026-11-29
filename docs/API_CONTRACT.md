# API Contract - Cake Academy (Flutter Web <-> Django)

Status: **proposed contract**. The Flutter remote repositories
(`lib/features/*/data/remote_*.dart`) already implement it against Dio and are
covered by tests using a fake HTTP adapter. No real backend exists yet, so none of
this has been verified against a live server.

## 1. Running the app against the API

```
flutter run -d chrome \
  --dart-define=APP_ENV=remote \
  --dart-define=API_BASE_URL=https://api.example.com/api/v1/
```

- Default is `APP_ENV=mock` (in-memory data, demo accounts, no network).
- Remote mode never falls back to mock data and never fakes success: every failure
  is mapped to a Persian `AppFailure` shown in the UI.
- Prefix: `/api/v1/`. All paths below are relative to it. JSON only, UTF-8.

## 2. Conventions

| Topic | Rule |
|---|---|
| Field names | `snake_case` |
| Ids | strings or integers (the client converts to strings) |
| Money | integer **Toman** (`price: 4800000`) |
| Datetimes | ISO 8601 with offset/`Z`, e.g. `2026-06-01T12:30:00Z`. Server is the only source of truth for every deadline. |
| Lists | `{ "results": [...] }` (a bare array is also accepted) |
| Mobile | normalized `09xxxxxxxxx` (the client normalizes Persian digits, `+98`, etc.; the server must validate again) |
| Enums | `course.type`: `online` / `in_person`; `level`: `beginner` / `intermediate` / `advanced`; `category`: `baking` / `decoration` / `fondant` / `dessert`; enrollment `status`: `pending_payment` / `pending_review` / `confirmed` / `rejected` / `expired`; `user.role`: `student` / `admin` |

### Errors
```json
{ "code": "capacity_full", "detail": "ظرفیت این گروه تکمیل شده است." }
```
`detail` must be a user-presentable **Persian** sentence; the client shows it as is.

| HTTP | Meaning in the client |
|---|---|
| 400 / 422 | `ValidationFailure(detail)` |
| 401 | `UnauthorizedFailure` (login failed / session expired) |
| 403 | `ForbiddenFailure` (wrong role). `code: "csrf_failed"` triggers one automatic token refresh + retry |
| 404 | `NotFoundFailure` |
| 409 `duplicate_enrollment` | `DuplicateEnrollmentFailure`; body **must** include `enrollment_id` of the existing active enrollment |
| 409 `capacity_full` | `CapacityFailure` |
| 409 (other) | `ConflictFailure(detail)` (duplicate mobile, expired enrollment, wrong state...) |
| 429 | generic "too many requests" message |
| 5xx / timeout / offline | generic server message / `NetworkFailure` |

## 3. Session, CSRF, CORS (important)

The client **does not store tokens** in SharedPreferences/localStorage.
Recommended: Django session or JWT in **httpOnly, Secure, SameSite** cookies.

- Flutter Web sends cookies with `withCredentials: true`.
- CORS: explicit allowed origin (no `*`), `Access-Control-Allow-Credentials: true`,
  allow headers `Content-Type, X-CSRFToken`.
- CSRF: `GET auth/csrf/` -> `{ "csrf_token": "..." }` (also sets the CSRF cookie).
  The client sends it as `X-CSRFToken` on POST/PUT/PATCH/DELETE. On 403
  `csrf_failed` it refetches once and retries.
- Every response should carry `X-Server-Time: <ISO 8601 UTC>` and expose it via
  `Access-Control-Expose-Headers: X-Server-Time`. The client uses it to correct the
  device clock so the 6h/24h countdowns match the server.
- Rate-limit `auth/login/` and `auth/register/`.

## 4. Endpoints

### Auth
| Method & path | Body | Success |
|---|---|---|
| `GET auth/csrf/` | - | `{csrf_token}` |
| `POST auth/register/` | `{first_name,last_name,mobile,password}` | 201 `User` (+ session cookie). 409 if mobile exists |
| `POST auth/login/` | `{mobile,password}` | `User` (+ cookie). 401 bad credentials |
| `POST auth/logout/` | - | 204/200 |
| `GET auth/me/` | - | `User`; **401 = no session** (client treats as signed out) |
| `PATCH auth/me/` | `{first_name,last_name,mobile}` | `User`. 409 if mobile belongs to another account |
| `GET admin/students/count/` | - | `{count}` (admin) |

`User = {id, first_name, last_name, mobile, role}`. No OTP / SMS.

### Public catalog
| Method & path | Success |
|---|---|
| `GET courses/` | published, non-archived: `{results:[CourseOverview]}` |
| `GET courses/{slug}/` | `CourseOverview` (404 if unpublished/archived) |

```
CourseOverview = { course: Course, sessions: [Session] }
Course = {id, slug, title, summary, description, cover_image, gallery[], type, level,
          category, price, duration_label, instructor_name, objectives[], equipment[],
          created_at, is_published, is_archived}
Session = {id, course_id, title, capacity, reserved_count, registration_opens_at,
           registration_closes_at, start_date, end_date, location|null,
           meetings:[{start,end}], registration_open}
```
`reserved_count` = confirmed + pending_payment + pending_review seats (live count).
In-person sessions have `location` and `meetings`; online sessions may leave them empty.

### Student enrollments (session cookie identifies the student)
| Method & path | Body | Success / errors |
|---|---|---|
| `POST enrollments/` | `{course_slug, session_id}` | 201 `Enrollment` with status `pending_payment`, `reservation_expires_at = now + 6h`. 409 `duplicate_enrollment` / `capacity_full`; 422 registration closed |
| `GET enrollments/mine/` | - | `{results:[Enrollment]}` newest first |
| `GET enrollments/{id}/` | - | `Enrollment` (404 if it is not the caller's) |
| `POST enrollments/{id}/report-payment/` | - | `Enrollment` -> `pending_review`, `review_expires_at = now + 24h`. **Only** reports the receipt, never approves. 409 if expired/confirmed/rejected. Idempotent when already `pending_review` |

```
Enrollment = {id, tracking_code, student_id, student_name, student_mobile, course_id,
  course_slug, course_title, course_type, session_id, session_title, session_start,
  session_location|null, price, created_at, reservation_expires_at,
  review_expires_at|null, status, events:[{at, message, status|null}]}
```
Course/session fields in `Enrollment` are **snapshots** taken at creation.
`tracking_code`: unique, e.g. `CK-7H3KQ9` (no ambiguous characters).

### Settings
| Method & path | Notes |
|---|---|
| `GET settings/public/` | `{name, description, phone, telegram_username, bank_card_number, cardholder_name, address, instagram, telegram_channel, hero_image, about_image, instructor_image, workshop_image}` (the four `*_image` fields are image URLs; if missing, the app uses its bundled defaults) |
| `PUT admin/settings/` | same body, admin only; returns the saved settings |

### Image uploads (admin)
Every image on the site (course cover, course gallery, home hero, academy intro,
instructor, workshop) is picked from the admin's phone gallery and uploaded first;
the course/settings payloads then carry only the returned URL.

| Method & path | Body | Success |
|---|---|---|
| `POST admin/uploads/images/` | `multipart/form-data`, one file in field `image` | 201 `{ "url": "https://.../media/<random>.jpg" }` |

The app pre-checks (JPEG/PNG/WebP by magic bytes, max 5 MB after the picker has
downscaled to 1280px and compressed) only for fast feedback. The **server must**:
- authenticate the admin and CSRF-check the request;
- validate the file **content** (not the extension / `Content-Type`), accept only
  JPEG, PNG, WebP; reject SVG and everything else with 415;
- enforce a size limit (413) and an image-dimension limit (decompression bombs);
- re-encode the image (strips EXIF/GPS and any embedded payload) and store it under
  a **random** file name in media/object storage - never use the client file name;
- serve it with a correct `Content-Type` and `X-Content-Type-Options: nosniff`,
  from a domain/path that cannot run scripts;
- return an absolute https URL that the Flutter app can load (CORS / CORP headers
  for images if served from another origin);
- optionally clean up uploads that are never referenced by a course/settings row.

### Admin (role `admin` required on **every** endpoint)
| Method & path | Body | Returns |
|---|---|---|
| `GET admin/dashboard/` | - | `{stats:{total_courses, published_courses, active_sessions, total_students, pending_review, pending_payment, confirmed, expiring_reservations}, activity:[{at,message,enrollment_id,student_name,course_title}]}` (`expiring_reservations` = active deadlines within 2h; `activity` = latest ~8 events) |
| `GET admin/courses/` | - | `{results:[{course, session_count, enrollment_count}]}` incl. drafts/archived |
| `POST admin/courses/` | Course payload | 201 `Course` (409 duplicate `slug`) |
| `GET admin/courses/{id}/` | - | `Course` |
| `PUT admin/courses/{id}/` | Course payload | `Course` |
| `POST admin/courses/{id}/publish/` | `{published}` | `Course` (422 when archived) |
| `POST admin/courses/{id}/archive/` | `{archived}` | `Course` (archiving also unpublishes) |
| `GET admin/sessions/` | - | `{results:[Session]}` |
| `POST admin/sessions/` | Session payload | 201 `Session` |
| `PUT admin/sessions/{id}/` | Session payload | `Session` |
| `POST admin/sessions/{id}/registration/` | `{open}` | `Session` |
| `GET admin/enrollments/` | - | `{results:[Enrollment]}` |
| `GET admin/enrollments/{id}/` | - | `Enrollment` |
| `POST admin/enrollments/{id}/approve/` | - | `Enrollment` -> `confirmed` (only from `pending_review`, else 409) |
| `POST admin/enrollments/{id}/reject/` | - | `Enrollment` -> `rejected`, seat released |

Course payload = the `Course` fields without `id` / `created_at`
(`slug,title,summary,description,cover_image,gallery,type,level,category,price,
duration_label,instructor_name,objectives,equipment,is_published`).
Session payload = `course_id,title,capacity,registration_opens_at,
registration_closes_at,start_date,end_date,location,meetings,registration_open`.
**No delete endpoint for courses**: courses with enrollment history are only archived.
There is no Telegram bot; after approval the admin adds the student to the private
channel manually.

## 5. Business rules the backend MUST enforce
The frontend is **not** an authority for capacity or payment approval.

1. **Capacity** - inside one DB transaction: `SELECT ... FOR UPDATE` the session row,
   count active enrollments (`pending_payment`, `pending_review`, `confirmed`) plus
   any seeded/manual reservations, reject with 409 `capacity_full` if
   `count >= capacity`, else insert. Never trust a client-sent count.
2. **Duplicate active enrollment** - partial unique constraint on
   `(student, session)` where `status IN (pending_payment, pending_review, confirmed)`;
   return 409 `duplicate_enrollment` + `enrollment_id`.
3. **Registration window** - `registration_open` and
   `registration_opens_at <= now < registration_closes_at`, using server time.
4. **Reservation timing**: `pending_payment` expires 6h after creation;
   `pending_review` expires 24h after the receipt report; expired/rejected release the
   seat. Enforce by a periodic job (Celery beat / management command every minute)
   **and** lazily on every read/write, inside the same locked transaction.
5. **Receipt report** only moves `pending_payment -> pending_review`; approval is an
   admin-only action allowed only from `pending_review`.
6. **Capacity edits** - reject lowering capacity below current active seats; reject
   moving a session that has enrollments to another course.
7. **Authorization** - every `admin/*` endpoint and student endpoint is checked
   server-side (the Flutter route guards are UX only). Students can read only their
   own enrollments.
8. **Security** - Django's password hashers (PBKDF2/Argon2), unique mobile, throttling,
   audit log for approve/reject, HTTPS, no secrets/bank data in logs.
9. **Payment details** are shown to students only through `settings/public/`; the
   current values in the mock are placeholders.

## 6. Client-side notes / limitations
- Availability labels on public pages use the device clock for the registration
  window; countdowns, expiry and all state changes use the server clock/timestamps.
- Remote mode does not auto-retry GET requests.
- `studentId` arguments in repositories are for the mock; remote mode ignores them.
