from rest_framework.authentication import SessionAuthentication


class SessionAuthWithHeader(SessionAuthentication):
    def authenticate_header(self, request):
        return "Session"
