from django.db import transaction

from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.core.permissions import IsAdminRole

from .models import CourseSession
from .serializers import SessionPayloadSerializer, SessionSerializer


class AdminSessionListView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def get(self, request):
        qs = CourseSession.objects.all().order_by("-created_at")
        return Response({"results": SessionSerializer(qs, many=True).data})

    def post(self, request):
        ser = SessionPayloadSerializer(data=request.data)
        ser.is_valid(raise_exception=True)
        session = ser.save()
        return Response(SessionSerializer(session).data, status=status.HTTP_201_CREATED)


class AdminSessionDetailView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def put(self, request, pk):
        try:
            session = CourseSession.objects.get(pk=pk)
        except CourseSession.DoesNotExist:
            return Response({"code": "not_found", "detail": "گروه مورد نظر پیدا نشد."}, status=status.HTTP_404_NOT_FOUND)
        ser = SessionPayloadSerializer(session, data=request.data)
        ser.is_valid(raise_exception=True)
        # course move validation
        new_course_id = request.data.get("course_id")
        if new_course_id is not None and str(new_course_id) != str(session.course_id):
            if session.enrollments.exists():
                return Response({"code": "conflict", "detail": "گ룹 دارای ثبت‌جان است و قابل انتقال به دوره دیگر نیست."}, status=status.HTTP_409_CONFLICT)
        # capacity validation
        new_capacity = request.data.get("capacity")
        if new_capacity is not None:
            reserved = session.active_reservation_count()
            if int(new_capacity) < reserved:
                return Response({"code": "conflict", "detail": "نمی‌توان ظرفیت را کمتر از تعداد رزروهای فعلی قرار داد."}, status=status.HTTP_409_CONFLICT)
        session = ser.save()
        return Response(SessionSerializer(session).data)


class AdminSessionRegistrationView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def post(self, request, pk):
        try:
            session = CourseSession.objects.get(pk=pk)
        except CourseSession.DoesNotExist:
            return Response({"code": "not_found", "detail": "گروه مورد نظر پیدا نشد."}, status=status.HTTP_404_NOT_FOUND)
        session.registration_open = bool(request.data.get("open", True))
        session.save(update_fields=["registration_open", "updated_at"])
        return Response(SessionSerializer(session).data)
