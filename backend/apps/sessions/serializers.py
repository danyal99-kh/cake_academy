from rest_framework import serializers

from .models import CourseSession


class SessionSerializer(serializers.ModelSerializer):
    course_id = serializers.IntegerField(source="course.id")
    reserved_count = serializers.SerializerMethodField()
    registration_opens_at = serializers.DateTimeField()
    registration_closes_at = serializers.DateTimeField()
    start_date = serializers.DateTimeField()
    end_date = serializers.DateTimeField()
    location = serializers.CharField(allow_null=True, allow_blank=True)

    class Meta:
        model = CourseSession
        fields = [
            "id",
            "course_id",
            "title",
            "capacity",
            "reserved_count",
            "registration_opens_at",
            "registration_closes_at",
            "start_date",
            "end_date",
            "location",
            "meetings",
            "registration_open",
        ]

    def get_reserved_count(self, obj):
        return obj.active_reservation_count()


class SessionPayloadSerializer(serializers.ModelSerializer):
    course_id = serializers.IntegerField(required=True)

    class Meta:
        model = CourseSession
        fields = [
            "course_id",
            "title",
            "capacity",
            "registration_opens_at",
            "registration_closes_at",
            "start_date",
            "end_date",
            "location",
            "meetings",
            "registration_open",
        ]

    def create(self, validated_data):
        course_id = validated_data.pop("course_id")
        from apps.courses.models import Course

        course = Course.objects.get(pk=course_id)
        return CourseSession.objects.create(course=course, **validated_data)

    def update(self, instance, validated_data):
        if "course_id" in validated_data:
            from apps.courses.models import Course

            instance.course = Course.objects.get(pk=validated_data.pop("course_id"))
        for k, v in validated_data.items():
            setattr(instance, k, v)
        instance.save()
        return instance
