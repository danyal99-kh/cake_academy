import pytest
from django.test import Client
from apps.accounts.models import User


@pytest.mark.django_db
def test_register_login_me_logout():
    c = Client(enforce_csrf_checks=True)
    # csrf
    r = c.get("/api/v1/auth/csrf/")
    assert r.status_code == 200
    token = r.json()["csrf_token"]
    r = c.post("/api/v1/auth/register/", {"first_name": "A", "last_name": "B", "mobile": "09123456789", "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    assert r.status_code == 201
    assert r.json()["role"] == "student"
    # me
    r = c.get("/api/v1/auth/me/")
    assert r.status_code == 200
    assert r.json()["mobile"] == "09123456789"
    # logout
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.post("/api/v1/auth/logout/", HTTP_X_CSRFTOKEN=token)
    assert r.status_code in (200, 204)
    r = c.get("/api/v1/auth/me/")
    assert r.status_code == 401


@pytest.mark.django_db
def test_duplicate_mobile():
    User.objects.create_user("09123456789", "Pass1234", first_name="A", last_name="B")
    c = Client(enforce_csrf_checks=True)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.post("/api/v1/auth/register/", {"first_name": "A", "last_name": "B", "mobile": "09123456789", "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    assert r.status_code == 409


@pytest.mark.django_db
def test_invalid_password_login():
    User.objects.create_user("09123456789", "Pass1234", first_name="A", last_name="B")
    c = Client(enforce_csrf_checks=True)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.post("/api/v1/auth/login/", {"mobile": "09123456789", "password": "wrong"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    assert r.status_code == 401


@pytest.mark.django_db
def test_profile_update_unique_mobile(student):
    other = User.objects.create_user("09129999999", "Pass1234", first_name="O", last_name="T")
    c = Client(enforce_csrf_checks=True)
    # login student
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post("/api/v1/auth/login/", {"mobile": student.mobile, "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    r = c.patch("/api/v1/auth/me/", {"first_name": "X", "last_name": "Y", "mobile": other.mobile}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    assert r.status_code == 409


@pytest.mark.django_db
def test_admin_students_count(admin_user, student):
    c = Client(enforce_csrf_checks=True)
    token = c.get("/api/v1/auth/csrf/").json()["csrf_token"]
    c.post("/api/v1/auth/login/", {"mobile": admin_user.mobile, "password": "Pass1234"}, content_type="application/json", HTTP_X_CSRFTOKEN=token)
    r = c.get("/api/v1/admin/students/count/")
    assert r.status_code == 200
    assert r.json()["count"] >= 1
