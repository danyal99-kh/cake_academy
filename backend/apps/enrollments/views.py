from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.core.permissions import IsAdminRole

from . import services
from .models import Enrollment, EnrollmentEvent
from .serializers import EnrollmentSerializer


def map_service_error(exc):
    code, *rest = exc.args[0] if isinstance(exc.args[0], tuple) else (str(exc),)
    # our services raise ValueError((code, detail, ...))
    if isinstance(exc.args[0], tuple):
        tup = exc.args[0]
        code = tup[0]
        detail = tup[1] if len(tup) > 1 else "خطا"
        extra = {}
        if len(tup) > 2:
            extra["enrollment_id"] = tup[2]
    else:
        code = "error"
        detail = str(exc)
        extra = {}
    if code == "duplicate_enrollment":
        payload = {"code": "duplicate_enrollment", "detail": detail, "enrollment_id": extra.get("enrollment_id")}
        return Response(payload, status=status.HTTP_409_CONFLICT)
    if code == "capacity_full":
        return Response({"code": "capacity_full", "detail": detail}, status=status.HTTP_409_CONFLICT)
    if code == "not_found":
        return Response({"code": "not_found", "detail": detail}, status=status.HTTP_404_NOT_FOUND)
    if code == "forbidden":
        return Response({"code": "forbidden", "detail": detail}, status=status.HTTP_403_FORBIDDEN)
    if code == "registration_closed":
        return Response({"code": "registration_closed", "detail": detail}, status=status.HTTP_422_UNPROCESSABLE_ENTITY)
    if code == "validation":
        return Response({"code": "validation_error", "detail": detail}, status=status.HTTP_400_BAD_REQUEST)
    # conflict default
    return Response({"code": "conflict", "detail": detail, **extra}, status=status.HTTP_409_CONFLICT)


class CreateEnrollmentView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        services.expire_stale_enrollments()
        course_slug = request.data.get("course_slug")
        session_id = request.data.get("session_id")
        try:
            enrollment = services.create_enrollment(request.user, course_slug, session_id)
        except ValueError as e:
            return map_service_error(e)
        except Exception as e:
            return Response({"code": "server_error", "detail": str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
        return Response(EnrollmentSerializer(enrollment).data, status=status.HTTP_201_CREATED)


class MyEnrollmentsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        services.expire_stale_enrollments()
        qs = Enrollment.objects.filter(student=request.user).order_by("-created_at")
        return Response({"results": EnrollmentSerializer(qs, many=True).data})


class EnrollmentDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        services.expire_stale_enrollments()
        try:
            enrollment = Enrollment.objects.get(pk=pk)
        except Enrollment.DoesNotExist:
            return Response({"code": "not_found", "detail": "ثبت‌نام یافت نشد."}, status=status.HTTP_404_NOT_FOUND)
        if enrollment.student_id != request.user.id and not getattr(request.user, "is_admin", False):
            return Response({"code": "not_found", "detail": "ثبت‌نام یافت نشد."}, status=status.HTTP_404_NOT_FOUND)
        return Response(EnrollmentSerializer(enrollment).data)


class ReportPaymentView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        services.expire_stale_enrollments()
        try:
            enrollment = Enrollment.objects.get(pk=pk)
        except Enrollment.DoesNotExist:
            return Response({"code": "not_found", "detail": "ثبت‌نام یافت نشد."}, status=status.HTTP_404_NOT_FOUND)
        if enrollment.student_id != request.user.id:
            return Response({"code": "not_found", "detail": "ثبت‌نام یافت نشد."}, status=status.HTTP_404_NOT_FOUND)
        try:
            enrollment = services.report_payment(enrollment, request.user)
        except ValueError as e:
            return map_service_error(e)
        return Response(EnrollmentSerializer(enrollment).data)


# Admin
class AdminEnrollmentListView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def get(self, request):
        services.expire_stale_enrollments()
        qs = Enrollment.objects.all().order_by("-created_at")
        return Response({"results": EnrollmentSerializer(qs, many=True).data})


class AdminEnrollmentDetailView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def get(self, request, pk):
        services.expire_stale_enrollments()
        try:
            enrollment = Enrollment.objects.get(pk=pk)
        except Enrollment.DoesNotExist:
            return Response({"code": "not_found", "detail": "ثبت‌نام یافت نشد."}, status=status.HTTP_404_NOT_FOUND)
        return Response(EnrollmentSerializer(enrollment).data)


class AdminApproveEnrollmentView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def post(self, request, pk):
        services.expire_stale_enrollments()
        try:
            enrollment = Enrollment.objects.get(pk=pk)
        except Enrollment.DoesNotExist:
            return Response({"code": "not_found", "detail": "ثبت‌نام یافت نشد."}, status=status.HTTP_404_NOT_FOUND)
        try:
            enrollment = services.approve_enrollment(enrollment, request.user)
        except ValueError as e:
            return map_service_error(e)
        return Response(EnrollmentSerializer(enrollment).data)


class AdminRejectEnrollmentView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def post(self, request, pk):
        services.expire_stale_enrollments()
        try:
            enrollment = Enrollment.objects.get(pk=pk)
        except Enrollment.DoesNotExist:
            return Response({"code": "not_found", "detail": "ثبت‌نام یافت نشد."}, status=status.HTTP_404_NOT_FOUND)
        try:
            enrollment = services.reject_enrollment(enrollment, request.user)
        except ValueError as e:
            return map_service_error(e)
        return Response(EnrollmentSerializer(enrollment).data)


from django.utils import timezone

class AdminDashboardView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def get(self, request):
        from apps.accounts.models import User
        from apps.courses.models import Course
        from apps.sessions.models import CourseSession
        from .models import Enrollment, EnrollmentEvent

        services.expire_stale_enrollments()
        now = timezone.now()
        two_hours = now + __import__("datetime").timedelta(hours=2)
        active_sessions = CourseSession.objects.count()
        expiring = Enrollment.objects.filter(
            status__in=["pending_payment", "pending_review"],
        ).filter(
            # reservation or review expiring within 2h
        )
        # compute expiring count
        expiring_count = 0
        for e in Enrollment.objects.filter(status__in=["pending_payment", "pending_review"]):
            dl = e.review_expires_at if e.status == "pending_review" else e.reservation_expires_at
            if dl and now < dl <= two_hours:
                expiring_count += 1

        activity_qs = EnrollmentEvent.objects.select_related("enrollment", "enrollment__student", "enrollment__course").order_by("-created_at")[:8]
        activity = []
        for ev in activity_qs:
            en = ev.enrollment
            activity.append({
                "at": ev.created_at,
                "message": ev.message,
                "enrollment_id": en.id,
                "student_name": f"{en.student.first_name} {en.student.last_name}".strip(),
                "course_title": en.course_title_snapshot,
            })

        stats = {
            "total_courses": Course.objects.count(),
            "published_courses": Course.objects.filter(is_published=True, is_archived=False).count(),
            "active_sessions": active_sessions,
            "total_students": User.objects.filter(role=User.Role.STUDENT).count(),
            "pending_review": Enrollment.objects.filter(status="pending_review").count(),
            "pending_payment": Enrollment.objects.filter(status="pending_payment").count(),
            "confirmed": Enrollment.objects.filter(status="confirmed").count(),
            "expiring_reservations": expiring_count,
        }
        return Response({"stats": stats, "activity": activity})
