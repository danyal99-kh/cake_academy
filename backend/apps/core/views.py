from django.http import JsonResponse


def csrf_failure(request, reason=""):
    return JsonResponse({"code": "csrf_failed", "detail": "اتصال به سایت قطع شد. لطفاً صفحه را رفرش کنید و دوباره تلاش کنید."}, status=403)
