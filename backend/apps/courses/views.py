from django.db.models import Count, Q
from django.db import transaction
from django.db.models import ProtectedError

from rest_framework import status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.core.permissions import IsAdminRole
from apps.audit.utils import log_action

from .models import Course
from .serializers import CoursePayloadSerializer, CourseSerializer

from apps.sessions.models import CourseSession
from apps.sessions.serializers import SessionPayloadSerializer, SessionSerializer


def course_overview(course):
    sessions = CourseSession.objects.filter(course=course)
    return {
        "course": CourseSerializer(course).data,
        "sessions": SessionSerializer(sessions, many=True).data,
    }


class PublicCourseListView(APIView):
    permission_classes = [AllowAny]

    def get(self, request):
        qs = Course.objects.filter(is_published=True, is_archived=False)
        data = [course_overview(c) for c in qs]
        return Response({"results": data})


class PublicCourseDetailView(APIView):
    permission_classes = [AllowAny]

    def get(self, request, slug):
        try:
            course = Course.objects.get(slug=slug, is_published=True, is_archived=False)
        except Course.DoesNotExist:
            return Response(
                {"code": "not_found", "detail": "دوره مورد نظر پیدا نشد."},
                status=status.HTTP_404_NOT_FOUND,
            )
        return Response(course_overview(course))


# Admin courses
class AdminCourseListView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def get(self, request):
        qs = Course.objects.all().order_by("-created_at")
        items = []
        for c in qs:
            items.append(
                {
                    "course": CourseSerializer(c).data,
                    "session_count": c.sessions.count(),
                    "enrollment_count": c.enrollments.count(),
                }
            )
        return Response({"results": items})

    def post(self, request):
        ser = CoursePayloadSerializer(data=request.data)
        ser.is_valid(raise_exception=True)
        # handle duplicate slug
        if Course.objects.filter(slug=ser.validated_data["slug"]).exists():
            return Response(
                {"code": "conflict", "detail": "این اسلاگ قبلاً استفاده شده است."},
                status=status.HTTP_409_CONFLICT,
            )
        course = ser.save()
        return Response(CourseSerializer(course).data, status=status.HTTP_201_CREATED)


class AdminCourseDetailView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def get(self, request, pk):
        try:
            course = Course.objects.get(pk=pk)
        except Course.DoesNotExist:
            return Response(
                {"code": "not_found", "detail": "دوره مورد نظر پیدا نشد."},
                status=status.HTTP_404_NOT_FOUND,
            )
        return Response(CourseSerializer(course).data)

    def delete(self, request, pk):
        # با ثبت‌نام، فقط وقتی حذف می‌شود که کلاینت صراحتاً تأیید کرده باشد
        force = str(request.query_params.get("force", "")).lower() in (
            "1",
            "true",
            "yes",
        )
        try:
            with transaction.atomic():
                course = Course.objects.select_for_update().get(pk=pk)
                enrollments_count = course.enrollments.count()
                if enrollments_count > 0 and not force:
                    return Response(
                        {
                            "code": "has_enrollments",
                            "detail": f"این دوره {enrollments_count} ثبت‌نام دارد. آیا از حذف آن مطمئن هستید؟",
                        },
                        status=status.HTTP_409_CONFLICT,
                    )
                title, cid = course.title, course.id
                # ابتدا ثبت‌نام‌ها (رویدادها CASCADE پاک می‌شوند)، بعد گروه‌ها، بعد دوره
                course.enrollments.all().delete()
                course.sessions.all().delete()
                course.delete()
        except Course.DoesNotExist:
            return Response(
                {"code": "not_found", "detail": "دوره مورد نظر پیدا نشد."},
                status=status.HTTP_404_NOT_FOUND,
            )
        except ProtectedError:
            return Response(
                {
                    "code": "conflict",
                    "detail": "این دوره وابستگی دارد و قابل حذف نیست. آن را آرشیو کنید.",
                },
                status=status.HTTP_409_CONFLICT,
            )
        log_action(
            request.user,
            "course_delete",
            "course",
            cid,
            f"{title} (enrollments deleted: {enrollments_count})",
        )
        return Response(status=status.HTTP_204_NO_CONTENT)

    def put(self, request, pk):
        try:
            course = Course.objects.get(pk=pk)
        except Course.DoesNotExist:
            return Response(
                {"code": "not_found", "detail": "دوره مورد نظر پیدا نشد."},
                status=status.HTTP_404_NOT_FOUND,
            )
        ser = CoursePayloadSerializer(course, data=request.data)
        ser.is_valid(raise_exception=True)
        # duplicate slug check
        new_slug = ser.validated_data.get("slug")
        if (
            new_slug
            and Course.objects.filter(slug=new_slug).exclude(pk=course.pk).exists()
        ):
            return Response(
                {"code": "conflict", "detail": "این اسلاگ قبلاً استفاده شده است."},
                status=status.HTTP_409_CONFLICT,
            )
        course = ser.save()
        return Response(CourseSerializer(course).data)


class AdminCoursePublishView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def post(self, request, pk):
        try:
            course = Course.objects.get(pk=pk)
        except Course.DoesNotExist:
            return Response(
                {"code": "not_found", "detail": "دوره مورد نظر پیدا نشد."},
                status=status.HTTP_404_NOT_FOUND,
            )
        published = bool(request.data.get("published", True))
        if published and course.is_archived:
            return Response(
                {
                    "code": "validation_error",
                    "detail": "دوره آرشیو شده قابل انتشار نیست.",
                },
                status=status.HTTP_422_UNPROCESSABLE_ENTITY,
            )
        course.is_published = published
        course.save(update_fields=["is_published", "updated_at"])
        log_action(
            request.user,
            "course_publish" if published else "course_unpublish",
            "course",
            course.id,
            course.title,
        )
        return Response(CourseSerializer(course).data)


class AdminCourseArchiveView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def post(self, request, pk):
        try:
            course = Course.objects.get(pk=pk)
        except Course.DoesNotExist:
            return Response(
                {"code": "not_found", "detail": "دوره مورد نظر پیدا نشد."},
                status=status.HTTP_404_NOT_FOUND,
            )
        archived = bool(request.data.get("archived", True))
        course.is_archived = archived
        if archived:
            course.is_published = False
        course.save(update_fields=["is_archived", "is_published", "updated_at"])
        log_action(
            request.user,
            "course_archive" if archived else "course_unarchive",
            "course",
            course.id,
            course.title,
        )
        return Response(CourseSerializer(course).data)
