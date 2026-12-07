from django.contrib.auth import login, logout
from rest_framework import status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle
from rest_framework.views import APIView

from .models import User, normalize_mobile
from .serializers import LoginSerializer, ProfileUpdateSerializer, RegisterSerializer, UserSerializer


class CsrfView(APIView):
    permission_classes = [AllowAny]

    def get(self, request):
        from django.middleware.csrf import get_token
        token = get_token(request)
        return Response({"csrf_token": token})


class RegisterView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "auth"

    def post(self, request):
        mobile = request.data.get("mobile")
        try:
            mobile = normalize_mobile(mobile)
        except Exception:
            mobile = None
        if mobile and User.objects.filter(mobile=mobile).exists():
            return Response({"code": "conflict", "detail": "این شماره موبایل قبلاً ثبت شده است. برای ورود، از دکمه ورود استفاده کنید."}, status=status.HTTP_409_CONFLICT)
        ser = RegisterSerializer(data=request.data)
        ser.is_valid(raise_exception=True)
        user = ser.save()
        login(request, user, backend="django.contrib.auth.backends.ModelBackend")
        return Response(UserSerializer(user).data, status=status.HTTP_201_CREATED)


class LoginView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "auth"

    def post(self, request):
        ser = LoginSerializer(data=request.data)
        ser.is_valid(raise_exception=True)
        user = ser.validated_data["user"]
        login(request, user, backend="django.contrib.auth.backends.ModelBackend")
        return Response(UserSerializer(user).data)


class LogoutView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        logout(request)
        return Response(status=status.HTTP_204_NO_CONTENT)


class MeView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(UserSerializer(request.user).data)

    def patch(self, request):
        ser = ProfileUpdateSerializer(data=request.data)
        ser.is_valid(raise_exception=True)
        user = request.user
        mobile = normalize_mobile(ser.validated_data["mobile"])
        if User.objects.filter(mobile=mobile).exclude(pk=user.pk).exists():
            return Response({"code": "conflict", "detail": "این شماره موبایل قبلاً ثبت شده است."}, status=status.HTTP_409_CONFLICT)
        user.first_name = ser.validated_data["first_name"].strip()
        user.last_name = ser.validated_data["last_name"].strip()
        user.mobile = mobile
        user.save()
        return Response(UserSerializer(user).data)


class StudentCountView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if not getattr(request.user, "is_admin", False):
            return Response({"code": "forbidden", "detail": "شما دسترسی به این بخش را ندارید."}, status=status.HTTP_403_FORBIDDEN)
        count = User.objects.filter(role=User.Role.STUDENT).count()
        return Response({"count": count})
