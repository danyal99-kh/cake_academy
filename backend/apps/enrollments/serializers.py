from rest_framework import serializers

from .models import Enrollment, EnrollmentEvent


class EnrollmentEventSerializer(serializers.ModelSerializer):
    at = serializers.DateTimeField(source="created_at")
    status = serializers.CharField(allow_null=True, required=False)

    class Meta:
        model = EnrollmentEvent
        fields = ["at", "message", "status"]


class EnrollmentSerializer(serializers.ModelSerializer):
    tracking_code = serializers.CharField(read_only=True)
    student_id = serializers.IntegerField(source="student.id", read_only=True)
    student_name = serializers.SerializerMethodField()
    student_mobile = serializers.CharField(source="student.mobile", read_only=True)
    course_id = serializers.IntegerField(source="course.id", read_only=True)
    course_slug = serializers.CharField(read_only=True)
    course_title = serializers.CharField(read_only=True)
    course_type = serializers.CharField(read_only=True)
    session_id = serializers.IntegerField(source="session.id", read_only=True)
    session_title = serializers.CharField(read_only=True)
    session_start = serializers.DateTimeField(read_only=True)
    session_location = serializers.CharField(read_only=True, allow_null=True)
    price = serializers.IntegerField(source="price_snapshot", read_only=True)
    created_at = serializers.DateTimeField(read_only=True)
    reservation_expires_at = serializers.DateTimeField(read_only=True, allow_null=True)
    review_expires_at = serializers.DateTimeField(read_only=True, allow_null=True)
    status = serializers.CharField(read_only=True)
    events = EnrollmentEventSerializer(many=True, read_only=True)

    class Meta:
        model = Enrollment
        fields = [
            "id", "tracking_code", "student_id", "student_name", "student_mobile",
            "course_id", "course_slug", "course_title", "course_type",
            "session_id", "session_title", "session_start", "session_location",
            "price", "created_at", "reservation_expires_at", "review_expires_at",
            "status", "events",
        ]

    def get_student_name(self, obj):
        return f"{obj.student.first_name} {obj.student.last_name}".strip()
