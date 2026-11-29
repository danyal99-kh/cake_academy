from django.core.management.base import BaseCommand
from django.utils import timezone
from datetime import timedelta

from apps.accounts.models import User
from apps.courses.models import Course
from apps.sessions.models import CourseSession
from apps.academy_settings.models import AcademySettings


class Command(BaseCommand):
    help = "Seed development data"

    def handle(self, *args, **options):
        if not User.objects.filter(mobile="09000000001").exists():
            User.objects.create_superuser("09000000001", "Admin12345", first_name="ادمین", last_name="سیستم", role=User.Role.ADMIN)
        if not User.objects.filter(mobile="09000000002").exists():
            User.objects.create_user("09000000002", "Student12345", first_name="دانشجو", last_name="نمونه", role=User.Role.STUDENT)

        if not Course.objects.exists():
            c = Course.objects.create(
                slug="cake-basics",
                title="مبانی کیک‌پزی",
                summary="دوره مقدماتی",
                description="توضیحات",
                cover_image="",
                gallery=[],
                type=Course.Type.IN_PERSON,
                level=Course.Level.BEGINNER,
                category=Course.Category.BAKING,
                price=4800000,
                duration_label="4 جلسه",
                instructor_name="مربی",
                objectives=["یادگیری پایه"],
                equipment=["فر"],
                is_published=True,
            )
            now = timezone.now()
            CourseSession.objects.create(
                course=c,
                title="گروه ۱",
                capacity=10,
                registration_opens_at=now - timedelta(days=1),
                registration_closes_at=now + timedelta(days=30),
                start_date=now + timedelta(days=7),
                end_date=now + timedelta(days=35),
                location="تهران",
                meetings=[],
                registration_open=True,
            )

        if not AcademySettings.objects.exists():
            AcademySettings.objects.create(name="Cake Academy", bank_card_number="0000 0000 0000 0000", cardholder_name="نمونه")
        self.stdout.write("seeded")
