import pytest
from django.test import Client
from apps.courses.models import Course
from apps.accounts.models import User


@pytest.mark.django_db
def test_public_courses_only_published(course, session):
    # archived course
    Course.objects.create(
        slug="arch",
        title="Arch",
        summary="",
        description="",
        type=Course.Type.ONLINE,
        level=Course.Level.BEGINNER,
        category=Course.Category.BAKING,
        price=1,
        is_published=True,
        is_archived=True,
    )
    # unpublished
    Course.objects.create(
        slug="draft",
        title="Draft",
        summary="",
        description="",
        type=Course.Type.ONLINE,
        level=Course.Level.BEGINNER,
        category=Course.Category.BAKING,
        price=1,
        is_published=False,
    )
    c = Client()
    r = c.get("/api/v1/courses/")
    assert r.status_code == 200
    slugs = [x["course"]["slug"] for x in r.json()["results"]]
    assert "c1" in slugs
    assert "arch" not in slugs
    assert "draft" not in slugs


@pytest.mark.django_db
def test_admin_delete_course(admin_user, course, session, student):
    from apps.enrollments import services

    # با ثبت‌نام: بدون تأیید حذف نمی‌شود
    services.create_enrollment(student, course.slug, session.id)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.delete(f"/api/v1/admin/courses/{course.id}/", HTTP_X_CSRFTOKEN=token)
    assert r.status_code == 409
    assert r.json()["code"] == "has_enrollments"
    assert Course.objects.filter(pk=course.pk).exists()

    # با تأیید (force) حذف می‌شود
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.delete(
        f"/api/v1/admin/courses/{course.id}/?force=true", HTTP_X_CSRFTOKEN=token
    )
    assert r.status_code == 204
    assert not Course.objects.filter(pk=course.pk).exists()
    # بدون ثبت‌نام: با گروه‌ها حذف می‌شود
    other = Course.objects.create(
        slug="tmp",
        title="Tmp",
        type="online",
        level="beginner",
        category="baking",
        price=1,
    )
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.delete(f"/api/v1/admin/courses/{other.id}/", HTTP_X_CSRFTOKEN=token)
    assert r.status_code == 204
    assert not Course.objects.filter(pk=other.pk).exists()


@pytest.mark.django_db
def test_public_course_detail_404_unpublished():
    Course.objects.create(
        slug="draft",
        title="Draft",
        summary="",
        description="",
        type=Course.Type.ONLINE,
        level=Course.Level.BEGINNER,
        category=Course.Category.BAKING,
        price=1,
        is_published=False,
    )
    c = Client()
    r = c.get("/api/v1/courses/draft/")
    assert r.status_code == 404


@pytest.mark.django_db
def test_admin_course_crud(admin_user):
    c = Client(enforce_csrf_checks=True)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post(
        "/api/v1/auth/login/",
        {"mobile": admin_user.mobile, "password": "Pass1234"},
        content_type="application/json",
        HTTP_X_CSRFTOKEN=token,
    )
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    payload = {
        "slug": "new-course",
        "title": "New",
        "summary": "",
        "description": "",
        "cover_image": "",
        "gallery": [],
        "type": "online",
        "level": "beginner",
        "category": "baking",
        "price": 5,
        "duration_label": "",
        "instructor_name": "",
        "objectives": [],
        "equipment": [],
        "is_published": False,
    }
    r = c.post(
        "/api/v1/admin/courses/",
        payload,
        content_type="application/json",
        HTTP_X_CSRFTOKEN=token,
    )
    assert r.status_code == 201
    cid = r.json()["id"]
    # publish
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.post(
        f"/api/v1/admin/courses/{cid}/publish/",
        {"published": True},
        content_type="application/json",
        HTTP_X_CSRFTOKEN=token,
    )
    assert r.status_code == 200
    assert r.json()["is_published"] is True
    # archive unpublishes
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.post(
        f"/api/v1/admin/courses/{cid}/archive/",
        {"archived": True},
        content_type="application/json",
        HTTP_X_CSRFTOKEN=token,
    )
    assert r.status_code == 200
    assert r.json()["is_archived"] is True
    assert r.json()["is_published"] is False
