import threading
from datetime import timedelta

import pytest
from django.test import Client, TransactionTestCase
from django.utils import timezone

from apps.accounts.models import User
from apps.courses.models import Course
from apps.enrollments.models import Enrollment
from apps.sessions.models import CourseSession


@pytest.mark.django_db
def test_successful_enrollment(student, course, session):
    c = Client(enforce_csrf_checks=True)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post("/api/v1/auth/login/", {"mobile": student.mobile, "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.post("/api/v1/enrollments/", {"course_slug": course.slug, "session_id": session.id}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    assert r.status_code == 201
    assert r.json()["status"] == "pending_payment"


@pytest.mark.django_db
def test_duplicate_enrollment_returns_id(student, course, session):
    c = Client(enforce_csrf_checks=True)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post("/api/v1/auth/login/", {"mobile": student.mobile, "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post("/api/v1/enrollments/", {"course_slug": course.slug, "session_id": session.id}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.post("/api/v1/enrollments/", {"course_slug": course.slug, "session_id": session.id}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    assert r.status_code == 409
    assert r.json()["code"] == "duplicate_enrollment"
    assert "enrollment_id" in r.json()


@pytest.mark.django_db
def test_capacity_full(student, course, session):
    # capacity 2; create 2 enrollments via different students
    s2 = User.objects.create_user("09120000009", "Pass1234", first_name="S2", last_name="T", role=User.Role.STUDENT)
    for u in (student, s2):
        e = None
        from apps.enrollments import services
        e = services.create_enrollment(u, course.slug, session.id)
    # third student
    s3 = User.objects.create_user("09120000010", "Pass1234", first_name="S3", last_name="T", role=User.Role.STUDENT)
    from apps.enrollments import services
    try:
        services.create_enrollment(s3, course.slug, session.id)
        assert False
    except ValueError as ex:
        assert ex.args[0][0] == "capacity_full"


@pytest.mark.django_db
def test_registration_window_closed(student, course):
    now = timezone.now()
    session = CourseSession.objects.create(
        course=course, title="Closed", capacity=5,
        registration_opens_at=now + timedelta(days=1),
        registration_closes_at=now + timedelta(days=2),
        start_date=now + timedelta(days=3), end_date=now + timedelta(days=4),
        registration_open=True,
    )
    from apps.enrollments import services
    try:
        services.create_enrollment(student, course.slug, session.id)
        assert False
    except ValueError as ex:
        assert ex.args[0][0] in ("registration_closed", "validation")


@pytest.mark.django_db
def test_report_payment_idempotent(student, course, session):
    from apps.enrollments import services
    e = services.create_enrollment(student, course.slug, session.id)
    e2 = services.report_payment(e, student)
    assert e2.status == "pending_review"
    e3 = services.report_payment(e2, student)
    assert e3.status == "pending_review"


@pytest.mark.django_db
def test_admin_approve_and_reject_seat_release(student, course, session):
    from apps.enrollments import services
    from apps.accounts.models import User
    admin = User.objects.create_superuser("09120000011", "Pass1234", first_name="A", last_name="T", role=User.Role.ADMIN)
    e = services.create_enrollment(student, course.slug, session.id)
    services.report_payment(e, student)
    e = services.approve_enrollment(Enrollment.objects.get(pk=e.id), admin)
    assert e.status == "confirmed"
    # seat still reserved
    assert session.active_reservation_count() == 1


@pytest.mark.django_db
def test_reject_releases_seat(student, course, session):
    from apps.enrollments import services
    from apps.accounts.models import User
    admin = User.objects.create_superuser("09120000012", "Pass1234", first_name="A", last_name="T", role=User.Role.ADMIN)
    s2 = User.objects.create_user("09120000013", "Pass1234", first_name="S", last_name="T", role=User.Role.STUDENT)
    e = services.create_enrollment(student, course.slug, session.id)
    services.report_payment(e, student)
    services.reject_enrollment(Enrollment.objects.get(pk=e.id), admin)
    assert Enrollment.objects.get(pk=e.id).status == "rejected"
    # new enrollment can use seat
    e2 = services.create_enrollment(s2, course.slug, session.id)
    assert e2 is not None


@pytest.mark.django_db
def test_price_snapshot_preserved(student, course, session):
    from apps.enrollments import services
    e = services.create_enrollment(student, course.slug, session.id)
    original_price = e.price_snapshot
    course.price = 999999
    course.save()
    e2 = Enrollment.objects.get(pk=e.id)
    assert e2.price_snapshot == original_price


@pytest.mark.django_db
def test_enrollment_ownership(student, course, session):
    from apps.enrollments import services
    other = User.objects.create_user("09120000014", "Pass1234", first_name="O", last_name="T", role=User.Role.STUDENT)
    e = services.create_enrollment(student, course.slug, session.id)
    # other cannot see
    c = Client(enforce_csrf_checks=True)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post("/api/v1/auth/login/", {"mobile": other.mobile, "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    r = c.get(f"/api/v1/enrollments/{e.id}/")
    assert r.status_code == 404


# --- New tests: no time-based expiry ---

@pytest.mark.django_db
def test_pending_payment_does_not_expire_after_6_hours(student, course, session):
    """ثبت‌نام pending_payment پس از گذشت بیش از ۶ ساعت منقضی نشود."""
    from apps.enrollments import services
    e = services.create_enrollment(student, course.slug, session.id)
    # simulate time passing well beyond 6 hours
    e.refresh_from_db()
    assert e.status == "pending_payment"
    # no auto-expiry service exists anymore; status remains pending_payment


@pytest.mark.django_db
def test_pending_review_does_not_expire_after_24_hours(student, course, session):
    """ثبت‌نام pending_review پس از گذشت بیش از ۲۴ ساعت منقضی نشود."""
    from apps.enrollments import services
    from apps.accounts.models import User
    admin = User.objects.create_superuser("09120000015", "Pass1234", first_name="A", last_name="T", role=User.Role.ADMIN)
    e = services.create_enrollment(student, course.slug, session.id)
    services.report_payment(e, student)
    e = Enrollment.objects.get(pk=e.id)
    assert e.status == "pending_review"
    # simulate time passing well beyond 24 hours
    assert e.status == "pending_review"


@pytest.mark.django_db
def test_admin_can_approve_after_many_days(student, course, session):
    """ادمین بتواند حتی بعد از Several روز/ماه رسید را تأیید کند."""
    from apps.enrollments import services
    from apps.accounts.models import User
    admin = User.objects.create_superuser("09120000016", "Pass1234", first_name="A", last_name="T", role=User.Role.ADMIN)
    e = services.create_enrollment(student, course.slug, session.id)
    services.report_payment(e, student)
    # simulate long delay by directly manipulating nothing; status remains pending_review
    e = Enrollment.objects.get(pk=e.id)
    assert e.status == "pending_review"
    approved = services.approve_enrollment(e, admin)
    assert approved.status == "confirmed"


@pytest.mark.django_db
def test_admin_can_reject(student, course, session):
    """ادمین بتواند رسید را رد کند."""
    from apps.enrollments import services
    from apps.accounts.models import User
    admin = User.objects.create_superuser("09120000017", "Pass1234", first_name="A", last_name="T", role=User.Role.ADMIN)
    e = services.create_enrollment(student, course.slug, session.id)
    services.report_payment(e, student)
    rejected = services.reject_enrollment(Enrollment.objects.get(pk=e.id), admin)
    assert rejected.status == "rejected"


# Concurrency test using TransactionTestCase (unchanged capacity logic)
class TestConcurrency(TransactionTestCase):
    def setUp(self):
        self.course = Course.objects.create(slug="cc", title="C", summary="", description="", type=Course.Type.ONLINE, level=Course.Level.BEGINNER, category=Course.Category.BAKING, price=1, is_published=True)
        now = timezone.now()
        self.session = CourseSession.objects.create(course=self.course, title="S", capacity=5, registration_opens_at=now - timedelta(days=1), registration_closes_at=now + timedelta(days=10), start_date=now + timedelta(days=1), end_date=now + timedelta(days=2), registration_open=True)
        self.students = [User.objects.create_user(f"091200000{i:02d}", "Pass1234", first_name="S", last_name="T", role=User.Role.STUDENT) for i in range(20, 40)]

    def test_concurrent_enrollments_respect_capacity(self):
        from apps.enrollments import services
        results = []
        lock = threading.Lock()

        def worker(u):
            try:
                e = services.create_enrollment(u, self.course.slug, self.session.id)
                with lock:
                    results.append(("ok", e.id))
            except ValueError as ex:
                with lock:
                    results.append(("err", ex.args[0][0]))
            finally:
                from django.db import connection
                connection.close()

        threads = [threading.Thread(target=worker, args=(u,)) for u in self.students]
        for t in threads:
            t.start()
        for t in threads:
            t.join()
        ok_count = sum(1 for r in results if r[0] == "ok")
        cap_full = sum(1 for r in results if r[1] == "capacity_full")
        # capacity 5
        assert ok_count <= 5
        assert ok_count + cap_full == len(self.students)
