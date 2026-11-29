from rest_framework import serializers

from .models import Course


class CourseSerializer(serializers.ModelSerializer):
    created_at = serializers.DateTimeField(format=None)

    class Meta:
        model = Course
        fields = [
            "id", "slug", "title", "summary", "description", "cover_image", "gallery",
            "type", "level", "category", "price", "duration_label", "instructor_name",
            "objectives", "equipment", "is_published", "is_archived", "created_at",
        ]
        # id as int; client converts to str


class CoursePayloadSerializer(serializers.ModelSerializer):
    class Meta:
        model = Course
        fields = [
            "slug", "title", "summary", "description", "cover_image", "gallery",
            "type", "level", "category", "price", "duration_label", "instructor_name",
            "objectives", "equipment", "is_published",
        ]
