from unittest.mock import patch

import pytest
from rest_framework.test import APIClient
from rest_framework.throttling import AnonRateThrottle

pytestmark = pytest.mark.django_db

PUZZLE_URL = "/api/puzzles/?date=2026-11-23"
HEALTH_URL = "/api/health/"
NYT_DATA = {"solution": "crest", "puzzle_number": 1618, "source": "nyt"}


@pytest.mark.parametrize("url", [HEALTH_URL, "/api/words/", PUZZLE_URL])
@patch("puzzles.views.fetch", return_value=NYT_DATA)
def test_every_endpoint_is_open_without_a_key(mock_fetch, url):
    # A fresh clone of the app sends no key, so nothing may require one.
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
