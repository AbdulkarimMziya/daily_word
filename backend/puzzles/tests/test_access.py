from datetime import date
from unittest.mock import patch

import pytest
from rest_framework.test import APIClient
from rest_framework.throttling import AnonRateThrottle

from puzzles.models import DailyPuzzle

pytestmark = pytest.mark.django_db

PUZZLE_URL = "/api/puzzles/?date=2026-11-23"
HEALTH_URL = "/api/health/"


@pytest.mark.parametrize("url", [HEALTH_URL, "/api/words/", "/api/words/version/", PUZZLE_URL])
def test_every_endpoint_is_open_without_a_key(url):
    # A fresh clone of the app sends no key, so nothing may require one.
    DailyPuzzle.objects.create(date=date(2026, 11, 23), puzzle_number=327, solution="crest")
    response = APIClient().get(url)

    assert response.status_code == 200


def test_too_many_requests_returns_429():
    # The rate limit is the API's only guard. The real limit (60/min) is read once at
    # startup, so lower it on the class for this test.
    with patch.object(AnonRateThrottle, "THROTTLE_RATES", {"anon": "2/min"}):
        client = APIClient()
        client.get(HEALTH_URL)
        client.get(HEALTH_URL)
        response = client.get(HEALTH_URL)

    assert response.status_code == 429
    # Tells the app how many seconds to wait before trying again.
    assert "Retry-After" in response.headers
