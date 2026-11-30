import secrets

from django.conf import settings
from rest_framework.permissions import BasePermission


class HasAPIKey(BasePermission):
    """Lets a request in only if its X-API-Key header matches settings.API_KEY.

    The project default (see REST_FRAMEWORK in settings), so every view is locked
    unless it sets its own permission_classes, like HealthView.
    """

    message = "A valid API key is required."

    def has_permission(self, request, view):
        # request.headers ignores capitals, so X-API-Key and x-api-key both match.
        sent = request.headers.get("X-API-Key")
        if not sent:
            return False
        # Takes the same time however close the guess is, so the key can't be found by timing.
        return secrets.compare_digest(sent, settings.API_KEY)
