from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework.permissions import AllowAny


class HealthView(APIView):
    # Public on purpose: the uptime ping and the app's wake-up call must reach
    # this without a key, even after the default permission requires one.
    def get(self, request):
        permission_classes = [AllowAny]

        return Response({"status": "ok"})
