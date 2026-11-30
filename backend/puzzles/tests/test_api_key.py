from unittest.mock import patch

import pytest
from rest_framework.test import APIClient
from rest_framework.throttling import AnonRateThrottle

pytestmark = pytest.mark.django_db

PUZZLE_URL = "/api/puzzles/?date=2026-11-23"
HEALTH_URL = "/api/health/"
NYT_DATA = {"solution": "crest", "puzzle_number": 1618, "source": "nyt"}


def client_with_key(key):
    client = APIClient()
    # Django stores headers as HTTP_ + the name in capitals, so X-API-Key becomes HTTP_X_API_KEY.
    client.credentials(HTTP_X_API_KEY=key)
    return client


def test_puzzles_without_a_key_returns_403():
    response = APIClient().get(PUZZLE_URL)

    assert response.status_code == 403
    assert response.json()["detail"] == "A valid API key is required."


def test_puzzles_with_a_wrong_key_returns_403():
    response = client_with_key("not-the-key").get(PUZZLE_URL)

    assert response.status_code == 403


@patch("puzzles.views.fetch", return_value=NYT_DATA)
def test_puzzles_with_the_right_key_returns_200(mock_fetch, api_key):
    response = client_with_key(api_key).get(PUZZLE_URL)

    assert response.status_code == 200


def test_health_stays_public_without_a_key():
    # The uptime ping sends no key; if AllowAny is ever removed from HealthView, this goes red.
    response = APIClient().get(HEALTH_URL)

    assert response.status_code == 200


def test_too_many_requests_returns_429():
    # The real limit (60/min) is read once at startup, so lower it on the class for this test.
    with patch.object(AnonRateThrottle, "THROTTLE_RATES", {"anon": "2/min"}):
        client = APIClient()
        client.get(HEALTH_URL)
        client.get(HEALTH_URL)
        response = client.get(HEALTH_URL)

    assert response.status_code == 429
    # Tells the app how many seconds to wait before trying again.
    assert "Retry-After" in response.headers
