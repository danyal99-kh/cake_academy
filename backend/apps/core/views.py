from django.http import JsonResponse


def csrf_failure(request, reason=""):
    return JsonResponse({"code": "csrf_failed", "detail": "CSRF token missing or invalid."}, status=403)
