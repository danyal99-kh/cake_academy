from django.db import models

from apps.courses.models import Course


class CourseSession(models.Model):
    course = models.ForeignKey(Course, on_delete=models.PROTECT, related_name="sessions")
    title = models.CharField(max_length=200)
    capacity = models.PositiveIntegerField(default=0)
    registration_opens_at = models.DateTimeField()
    registration_closes_at = models.DateTimeField()
    start_date = models.DateTimeField()
    end_date = models.DateTimeField()
    location = models.CharField(max_length=300, blank=True, null=True)
    meetings = models.JSONField(default=list, blank=True)
    registration_open = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["start_date"]

    def __str__(self):
        return self.title

    def active_reservation_count(self):
        # imported lazily to avoid circular
        from apps.enrollments.models import Enrollment
        return Enrollment.objects.filter(session=self, status__in=["pending_payment", "pending_review", "confirmed"]).count()
