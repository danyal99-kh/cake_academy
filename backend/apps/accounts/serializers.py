from django.contrib.auth import authenticate
from rest_framework import exceptions
from rest_framework import serializers

from .models import User, normalize_mobile


class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ["id", "first_name", "last_name", "mobile", "role"]


class RegisterSerializer(serializers.Serializer):
    first_name = serializers.CharField(max_length=100)
    last_name = serializers.CharField(max_length=100)
    mobile = serializers.CharField(max_length=20)
    password = serializers.CharField(min_length=6, write_only=True)

    def validate_mobile(self, value):
        try:
            return normalize_mobile(value)
        except ValueError:
            raise serializers.ValidationError("شماره موبایل صحیح نیست. لطفاً عدد صحیح را وارد کنید.")

    def validate(self, attrs):
        if User.objects.filter(mobile=attrs["mobile"]).exists():
            raise serializers.ValidationError({"mobile": "این شماره موبایل قبلاً ثبت شده است."})
        return attrs

    def create(self, validated_data):
        user = User.objects.create_user(
            mobile=validated_data["mobile"],
            password=validated_data["password"],
            first_name=validated_data["first_name"].strip(),
            last_name=validated_data["last_name"].strip(),
            role=User.Role.STUDENT,
        )
        return user


class LoginSerializer(serializers.Serializer):
    mobile = serializers.CharField()
    password = serializers.CharField(write_only=True)

    def validate(self, attrs):
        try:
            mobile = normalize_mobile(attrs["mobile"])
        except ValueError:
            raise serializers.ValidationError("شماره موبایل صحیح نیست. لطفاً عدد صحیح را وارد کنید.")
        user = authenticate(username=mobile, password=attrs["password"])
        if not user:
            raise exceptions.AuthenticationFailed("شماره موبایل یا رمز عبور اشتباه است.")
        if not user.is_active:
            raise serializers.ValidationError("حساب کاربری شما غیرفعال است.")
        attrs["user"] = user
        return attrs


class ProfileUpdateSerializer(serializers.Serializer):
    first_name = serializers.CharField(max_length=100)
    last_name = serializers.CharField(max_length=100)
    mobile = serializers.CharField(max_length=20)

    def validate_mobile(self, value):
        try:
            return normalize_mobile(value)
        except ValueError:
            raise serializers.ValidationError("شماره موبایل صحیح نیست. لطفاً عدد صحیح را وارد کنید.")
