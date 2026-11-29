# Cake Academy Backend

Django + DRF + PostgreSQL backend for Cake Academy.

## Architecture
- apps/accounts: users, auth, CSRF
- apps/courses: courses
- apps/sessions (course_sessions): sessions
- apps/enrollments: enrollment engine
- apps/academy_settings: settings
- apps/media: image uploads
- apps/audit: audit logs
- apps/core: middleware, permissions, exceptions, urls

## Requirements
- Python 3.12+
- PostgreSQL 14+
- Redis (optional, for Celery)

## Installation
```
cd backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements/dev.txt
cp .env.example .env
```

## Environment
Edit `.env` with DB credentials and secrets.

## PostgreSQL setup
Create database and user:
```
CREATE USER cake_user WITH PASSWORD 'cake_pass';
CREATE DATABASE cake_academy OWNER cake_user;
ALTER USER cake_user CREATEDB;
```

## Migrations
```
export DJANGO_SETTINGS_MODULE=config.settings.development
python manage.py migrate
python manage.py seed_dev
```

## Superuser
```
python manage.py createsuperuser
```
Or use seed_dev (admin: 09000000001 / Admin12345).

## Run server
```
python manage.py runserver 127.0.0.1:8000
```

## Tests
```
pytest
```
Use PostgreSQL. For concurrency tests, PostgreSQL is required.

## Image storage
Uploaded images stored under `media/uploads/`. Served in dev via Django static. In production configure media storage and absolute HTTPS URLs.

## Production
Use config.settings.production, secure cookies, HTTPS, gunicorn, and a real media backend.

## Frontend connection
```
flutter run -d chrome \
  --dart-define=APP_ENV=remote \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1/
```
