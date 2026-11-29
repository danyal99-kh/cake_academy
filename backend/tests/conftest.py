import pytest
from django.utils import timezone
from datetime import timedelta

from apps.accounts.models import User
from apps.courses.models import Course
from apps.sessions.models import CourseSession


@pytest.fixture
def student(db):
    return User.objects.create_user("09120000001", "Pass1234", first_name="Ali", last_name="Test", role=User.Role.STUDENT)


@pytest.fixture
def admin_user(db):
    return User.objects.create_superuser("09120000002", "Pass1234", first_name="Admin", last_name="Test", role=User.Role.ADMIN)


@pytest.fixture
def course(db):
    return Course.objects.create(
        slug="c1",
        title="Course 1",
        summary="s",
        description="d",
        type=Course.Type.ONLINE,
        level=Course.Level.BEGINNER,
        category=Course.Category.BAKING,
        price=1000,
        is_published=True,
    )


@pytest.fixture
def session(db, course):
    now = timezone.now()
    return CourseSession.objects.create(
        course=course,
        title="S1",
        capacity=2,
        registration_opens_at=now - timedelta(days=1),
        registration_closes_at=now + timedelta(days=10),
        start_date=now + timedelta(days=1),
        end_date=now + timedelta(days=2),
        registration_open=True,
    )
