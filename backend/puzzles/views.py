from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView


class HealthView(APIView):
    # Public on purpose: the uptime ping and the app's wake-up call must reach
    # this without a key, even after the default permission requires one.
    permission_classes = [AllowAny]

    def get(self, request):
        return Response({"status": "ok"})
