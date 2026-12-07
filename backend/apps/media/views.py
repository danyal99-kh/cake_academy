import io
import os
import uuid

import cloudinary
from cloudinary import uploader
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
            return Response(
                {"code": "validation_error", "detail": "هیچ فایلی ارسال نشده است. لطفاً یک تصویر انتخاب کنید."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if f.size > MAX_SIZE:
            return Response(
                {"code": "validation_error", "detail": "حجم فایل بیشتر از ۵ مگابایت است. لطفاً تصویر کوچکتری انتخاب کنید."},
                status=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            )

        data = f.read()
        fmt = detect_format(data)

        if fmt is None:
            return Response(
                {"code": "validation_error", "detail": "این فرمت فایل پشتیبانی نمی‌شود. لطفاً فایل JPG، PNG یا WebP آپلود کنید."},
                status=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            )

        try:
            img = Image.open(io.BytesIO(data))
            img.verify()
            img = Image.open(io.BytesIO(data))
        except Exception:
            return Response(
                {"code": "validation_error", "detail": "فایل تصویر معتبر نیست. لطفاً یک تصویر واقعی آپلود کنید."},
                status=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            )

        if img.width > MAX_DIM or img.height > MAX_DIM:
            return Response(
                {"code": "validation_error", "detail": "ابعاد تصویر بسیار بزرگ است. لطفاً تصویر با ابعاد کوچک‌تر آپلود کنید."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        out_format = "JPEG" if fmt == "JPEG" else fmt

        if out_format == "JPEG" and img.mode not in ("RGB", "L"):
            img = img.convert("RGB")

        buf = io.BytesIO()
        save_kwargs = {"quality": 85} if out_format == "JPEG" else {}
        img.save(buf, format=out_format, **save_kwargs)
        buf.seek(0)

        cloud_name = os.getenv("CLOUDINARY_CLOUD_NAME")
        api_key = os.getenv("CLOUDINARY_API_KEY")
        api_secret = os.getenv("CLOUDINARY_API_SECRET")

        if not all((cloud_name, api_key, api_secret)):
            return Response(
                {"code": "storage_not_configured", "detail": "فضای ذخیره‌سازی تصاویر هنوز تنظیم نشده است."},
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )

        try:
            cloudinary.config(
                cloud_name=cloud_name,
                api_key=api_key,
                api_secret=api_secret,
                secure=True,
            )

            result = uploader.upload(
                buf,
                folder="cake-academy/uploads",
                public_id=uuid.uuid4().hex,
                resource_type="image",
                overwrite=False,
            )

            url = result.get("secure_url")
            if not url:
                raise RuntimeError("Cloudinary did not return a secure URL")

        except Exception:
            return Response(
                {"code": "storage_error", "detail": "ذخیره تصویر انجام نشد. لطفاً دوباره تلاش کنید."},
                status=status.HTTP_502_BAD_GATEWAY,
            )

        return Response({"url": url}, status=status.HTTP_201_CREATED)
