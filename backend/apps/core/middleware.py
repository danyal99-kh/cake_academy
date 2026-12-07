from datetime import datetime, timezone as tz

from django.http import JsonResponse
from django.middleware.csrf import CsrfViewMiddleware


def _dummy_view(request):
    return None


class ServerTimeMiddleware:
    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        response = self.get_response(request)
        try:
            response["X-Server-Time"] = datetime.now(tz.utc).isoformat().replace("+00:00", "Z")
            response["Access-Control-Expose-Headers"] = "X-Server-Time"
        except Exception:
            pass
        return response


class CSRFAPIEnforcementMiddleware:
    UNSAFE = {"POST", "PUT", "PATCH", "DELETE"}

    def __init__(self, get_response):
        self.get_response = get_response
        self._csrf_mw = CsrfViewMiddleware(get_response)

    def __call__(self, request):
        if request.method in self.UNSAFE and request.path.startswith("/api/"):
            result = self._csrf_mw.process_view(request, _dummy_view, (), {})
            if result is not None:
                return JsonResponse({"code": "csrf_failed", "detail": "اتصال به سایت قطع شد. لطفاً صفحه را رفرش کنید و دوباره تلاش کنید."}, status=403)
        return self.get_response(request)
