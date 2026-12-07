from django.conf import settings
from django.db import models
from django.db.models import Q

from apps.courses.models import Course
from apps.sessions.models import CourseSession


class Enrollment(models.Model):
    class Status(models.TextChoices):
        PENDING_PAYMENT = "pending_payment", "pending_payment"
        PENDING_REVIEW = "pending_review", "pending_review"
        CONFIRMED = "confirmed", "confirmed"
        REJECTED = "rejected", "rejected"
        EXPIRED = "expired", "expired"

    ACTIVE_STATUSES = ["pending_payment", "pending_review", "confirmed"]

    student = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="enrollments")
    course = models.ForeignKey(Course, on_delete=models.PROTECT, related_name="enrollments")
    session = models.ForeignKey(CourseSession, on_delete=models.PROTECT, related_name="enrollments")
    tracking_code = models.CharField(max_length=20, unique=True)

    status = models.CharField(max_length=20, choices=Status.choices, default=Status.PENDING_PAYMENT)

    # snapshots
    price_snapshot = models.IntegerField(default=0)
    course_title_snapshot = models.CharField(max_length=200, blank=True)
    course_slug_snapshot = models.CharField(max_length=120, blank=True)
    course_type_snapshot = models.CharField(max_length=20, blank=True)
    session_title_snapshot = models.CharField(max_length=200, blank=True)
    session_start_snapshot = models.DateTimeField(null=True, blank=True)
    session_location_snapshot = models.CharField(max_length=300, blank=True, null=True)

    created_at = models.DateTimeField(auto_now_add=True)
    reservation_expires_at = models.DateTimeField(null=True, blank=True)
    review_expires_at = models.DateTimeField(null=True, blank=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at"]
        constraints = [
            models.UniqueConstraint(
                fields=["student", "session"],
                condition=Q(status__in=["pending_payment", "pending_review", "confirmed"]),
                name="unique_active_enrollment_per_session",
            )
        ]

    @property
    def price(self):
        return self.price_snapshot

    @property
    def course_title(self):
        return self.course_title_snapshot

    @property
    def course_slug(self):
        return self.course_slug_snapshot

    @property
    def course_type(self):
        return self.course_type_snapshot

    @property
    def session_title(self):
        return self.session_title_snapshot

    @property
    def session_start(self):
        return self.session_start_snapshot

    @property
    def session_location(self):
        return self.session_location_snapshot


class EnrollmentEvent(models.Model):
    enrollment = models.ForeignKey(Enrollment, on_delete=models.CASCADE, related_name="events")
    status = models.CharField(max_length=20, blank=True, null=True)
    message = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)
    actor = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True)

    class Meta:
        ordering = ["created_at"]
