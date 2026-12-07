from rest_framework import status
from rest_framework.response import Response
from rest_framework.views import exception_handler


def custom_exception_handler(exc, context):
    response = exception_handler(exc, context)
    if response is None:
        return Response({"code": "server_error", "detail": "هیّ، یک مشکلی پیش آمد. لطفاً کمی بعد دوباره تلاش کنید."}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
    data = response.data
    code = None
    detail = None
    if isinstance(data, dict):
        if "code" in data:
            code = data.get("code")
        if "detail" in data:
            detail = data.get("detail")
        if code is None and "non_field_errors" in data:
            detail = data["non_field_errors"][0] if data["non_field_errors"] else detail
        if detail is None:
            for k, v in data.items():
                if isinstance(v, list) and v:
                    detail = v[0]
                    break
                if isinstance(v, str):
                    detail = v
                    break
    if code is None:
        code = "validation_error" if response.status_code in (400, 422) else "error"
    if detail is None:
        detail = "اطلاعات واردشده کامل و درست نیست. لطفاً مقادیر را بررسی و دوباره تلاش کنید."
    response.data = {"code": code, "detail": str(detail)}
    if isinstance(data, dict) and "enrollment_id" in data:
        response.data["enrollment_id"] = data["enrollment_id"]
    return response
