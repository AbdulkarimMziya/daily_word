from datetime import date, timedelta
from unittest.mock import patch

import pytest
from django.utils import timezone
from rest_framework.test import APIClient

from puzzles.models import DailyPuzzle
from puzzles.services.nyt import FetchError
from puzzles.tests.conftest import TEST_API_KEY

pytestmark = pytest.mark.django_db

URL = "/api/puzzles/"
# The view imports fetch by name, so patch the name the view looks up.
FETCH = "puzzles.views.fetch"
NYT_DATA = {"solution": "crest", "puzzle_number": 1618, "source": "nyt"}


def get(params):
    # The endpoint is locked by default, so every request here sends the test key.
    client = APIClient()
    client.credentials(HTTP_X_API_KEY=TEST_API_KEY)
    return client.get(URL, params)


def utc_today():
    # USE_TZ is on, so timezone.now() is in UTC regardless of where the server runs.
    return timezone.now().date()


# ---------- 400: bad or out-of-range dates ----------

@pytest.mark.parametrize(
    "params",
    [{}, {"date": ""}, {"date": "banana"}, {"date": "2026-13-40"}, {"date": "23-11-2026"}],
    ids=["missing", "empty", "not-a-date", "impossible", "wrong-order"],
)
@patch(FETCH)
def test_bad_date_returns_400_without_calling_nyt(mock_fetch, params):
    response = get(params)

    assert response.status_code == 400
    assert "detail" in response.json()
    mock_fetch.assert_not_called()


@patch(FETCH)
def test_date_before_wordle_began_returns_400(mock_fetch):
    response = get({"date": "2021-06-18"})

    assert response.status_code == 400
    mock_fetch.assert_not_called()


@patch(FETCH)
def test_date_after_tomorrow_utc_returns_400(mock_fetch):
    # Anything later would hand out a puzzle nobody in the world is playing yet.
    day_after_tomorrow = utc_today() + timedelta(days=2)

    response = get({"date": day_after_tomorrow.isoformat()})

    assert response.status_code == 400
    mock_fetch.assert_not_called()


@patch(FETCH)
def test_tomorrow_utc_is_allowed(mock_fetch):
    # Players east of UTC (Sydney, Tokyo) are already on tomorrow's puzzle.
    mock_fetch.return_value = NYT_DATA

    response = get({"date": (utc_today() + timedelta(days=1)).isoformat()})

    assert response.status_code == 200


# ---------- 200: from the database, or fetched and saved ----------

@patch(FETCH)
def test_saved_puzzle_is_returned_without_calling_nyt(mock_fetch):
    DailyPuzzle.objects.create(date=date(2026, 11, 23), puzzle_number=1618, solution="crest")

    response = get({"date": "2026-11-23"})

    assert response.status_code == 200
    body = response.json()
    assert body["date"] == "2026-11-23"
    assert body["puzzle_number"] == 1618
    assert body["solution"] == "crest"
    # Phones compare this to spot a corrected answer.
    assert "updated_at" in body
    mock_fetch.assert_not_called()


@patch(FETCH)
def test_unsaved_puzzle_is_fetched_once_and_saved(mock_fetch):
    mock_fetch.return_value = NYT_DATA

    response = get({"date": "2026-11-23"})

    assert response.status_code == 200
    assert response.json()["solution"] == "crest"
    mock_fetch.assert_called_once_with(date(2026, 11, 23))
    puzzle = DailyPuzzle.objects.get(date=date(2026, 11, 23))
    assert puzzle.solution == "crest"
    assert puzzle.source == DailyPuzzle.Source.NYT


@patch(FETCH)
def test_second_request_reads_the_saved_row(mock_fetch):
    mock_fetch.return_value = NYT_DATA

    get({"date": "2026-11-23"})
    get({"date": "2026-11-23"})

    mock_fetch.assert_called_once()
    assert DailyPuzzle.objects.count() == 1


# ---------- 502: NYT failed ----------

@patch(FETCH)
def test_nyt_failure_returns_502_and_saves_nothing(mock_fetch):
    mock_fetch.side_effect = FetchError("NYT request failed: 503")

    response = get({"date": "2026-11-23"})

    # 502, not 500: my server is fine; the one behind it failed.
    assert response.status_code == 502
    assert "detail" in response.json()
    assert DailyPuzzle.objects.count() == 0
