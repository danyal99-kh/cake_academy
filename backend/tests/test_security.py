import pytest
from django.test import Client

from apps.accounts.models import User


@pytest.mark.django_db
def test_student_cannot_access_admin(student):
    c = Client(enforce_csrf_checks=True)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post("/api/v1/auth/login/", {"mobile": student.mobile, "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    r = c.get("/api/v1/admin/courses/")
    assert r.status_code == 403


@pytest.mark.django_db
def test_csrf_failure():
    c = Client(enforce_csrf_checks=True)
    r = c.post("/api/v1/auth/login/", {"mobile": "09000000002", "password": "x"}, content_type="application/json")
    assert r.status_code == 403
    assert r.json().get("code") == "csrf_failed"


@pytest.mark.django_db
def test_unauthenticated_me():
    c = Client()
    r = c.get("/api/v1/auth/me/")
    assert r.status_code == 401


@pytest.mark.django_db
def test_image_upload_invalid(student):
    c = Client(enforce_csrf_checks=True)
    # login student (not admin) should be forbidden
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post("/api/v1/auth/login/", {"mobile": student.mobile, "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    # make a fake svg
    import io
    f = io.BytesIO(b"<svg></svg>")
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.post("/api/v1/admin/uploads/images/", {"image": f}, HTTP_X_CSRFTOKEN=token)
    assert r.status_code in (401, 403)


@pytest.mark.django_db
def test_image_upload_oversized(admin_user):
    from django.test import Client
    c = Client(enforce_csrf_checks=True)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post("/api/v1/auth/login/", {"mobile": admin_user.mobile, "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    import io
    big = io.BytesIO(b"\xff\xd8\xff" + b"0" * (6 * 1024 * 1024))
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.post("/api/v1/admin/uploads/images/", {"image": big}, HTTP_X_CSRFTOKEN=token, content_type="multipart/form-data")
    # may be 400/413
    assert r.status_code in (400, 413, 415)


@pytest.mark.django_db
def test_image_upload_valid(admin_user):
    c = Client(enforce_csrf_checks=True)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post("/api/v1/auth/login/", {"mobile": admin_user.mobile, "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    from PIL import Image
    import io
    img = Image.new("RGB", (10, 10), "red")
    buf = io.BytesIO()
    img.save(buf, format="JPEG")
    buf.seek(0)
    buf.name = "t.jpg"
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.post("/api/v1/admin/uploads/images/", {"image": buf}, HTTP_X_CSRFTOKEN=token)
    assert r.status_code == 201
    assert "url" in r.json()
