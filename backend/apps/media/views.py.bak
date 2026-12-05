import io
import os
import uuid

from django.conf import settings
from PIL import Image

from rest_framework import status
from rest_framework.parsers import MultiPartParser
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle
from rest_framework.views import APIView

from apps.core.permissions import IsAdminRole

MAX_SIZE = 5 * 1024 * 1024
MAX_DIM = 4096


def detect_format(data: bytes):
    if data.startswith(b"\xff\xd8\xff"):
        return "JPEG"
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "PNG"
    if data.startswith(b"RIFF") and data[8:12] == b"WEBP":
        return "WEBP"
    return None


class ImageUploadView(APIView):
    permission_classes = [IsAuthenticated, IsAdminRole]
    parser_classes = [MultiPartParser]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "upload"

    def post(self, request):
        f = request.FILES.get("image")
        if not f:
            return Response({"code": "validation_error", "detail": "فایلی ارسال نشد."}, status=status.HTTP_400_BAD_REQUEST)
        if f.size > MAX_SIZE:
            return Response({"code": "validation_error", "detail": "حجم فایل بیشتر از حد مجاز است."}, status=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE)
        data = f.read()
        fmt = detect_format(data)
        if fmt is None:
            return Response({"code": "validation_error", "detail": "نوع فایل مجاز نیست. فقط JPG، PNG یا WebP."}, status=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE)
        try:
            img = Image.open(io.BytesIO(data))
            img.verify()
            img = Image.open(io.BytesIO(data))
        except Exception:
            return Response({"code": "validation_error", "detail": "فایل تصویر معتبر نیست."}, status=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE)
        if img.width > MAX_DIM or img.height > MAX_DIM:
            return Response({"code": "validation_error", "detail": "ابعاد تصویر بیش از حد مجاز است."}, status=status.HTTP_400_BAD_REQUEST)

        out_format = "JPEG" if fmt == "JPEG" else ("PNG" if fmt == "PNG" else "WEBP")
        ext = "jpg" if out_format == "JPEG" else ("png" if out_format == "PNG" else "webp")
        if out_format == "JPEG" and img.mode not in ("RGB", "L"):
            img = img.convert("RGB")
        buf = io.BytesIO()
        save_kwargs = {}
        if out_format == "JPEG":
            save_kwargs["quality"] = 85
        img.save(buf, format=out_format, **save_kwargs)
        buf.seek(0)

        name = f"{uuid.uuid4().hex}.{ext}"
        rel_dir = "uploads"
        full_dir = os.path.join(settings.MEDIA_ROOT, rel_dir)
        os.makedirs(full_dir, exist_ok=True)
        full_path = os.path.join(full_dir, name)
        with open(full_path, "wb") as fh:
            fh.write(buf.read())

        url = request.build_absolute_uri(settings.MEDIA_URL + rel_dir + "/" + name)
        return Response({"url": url}, status=status.HTTP_201_CREATED)
