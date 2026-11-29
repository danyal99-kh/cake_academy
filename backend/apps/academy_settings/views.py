from rest_framework import status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.core.permissions import IsAdminRole
from apps.audit.utils import log_action

from .models import AcademySettings


class AcademySettingsSerializer:
    pass


def get_or_create_settings():
    obj = AcademySettings.objects.first()
    if obj is None:
        obj = AcademySettings.objects.create()
    return obj


def serialize(obj):
    return {
        "name": obj.name,
        "description": obj.description,
        "phone": obj.phone,
        "telegram_username": obj.telegram_username,
        "bank_card_number": obj.bank_card_number,
        "cardholder_name": obj.cardholder_name,
        "address": obj.address,
        "instagram": obj.instagram,
        "telegram_channel": obj.telegram_channel,
        "hero_image": obj.hero_image,
        "about_image": obj.about_image,
        "instructor_image": obj.instructor_image,
        "workshop_image": obj.workshop_image,
    }


class PublicSettingsView(APIView):
    permission_classes = [AllowAny]

    def get(self, request):
        return Response(serialize(get_or_create_settings()))


class AdminSettingsView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]

    def put(self, request):
        obj = get_or_create_settings()
        data = request.data
        for field in ["name", "description", "phone", "telegram_username", "bank_card_number",
                      "cardholder_name", "address", "instagram", "telegram_channel",
                      "hero_image", "about_image", "instructor_image", "workshop_image"]:
            if field in data:
                setattr(obj, field, data[field])
        obj.save()
        log_action(request.user, "settings_update", "academy_settings", obj.id, "updated")
        return Response(serialize(obj))
