from datetime import timedelta

import pytest
from django.utils import timezone
from rest_framework.test import APIClient

from puzzles.models import DailyPuzzle

pytestmark = pytest.mark.django_db

URL = "/api/puzzles/"


def get(params):
    return APIClient().get(URL, params)


def utc_today():
    # USE_TZ is on, so timezone.now() is in UTC regardless of where the server runs.
    return timezone.now().date()


def schedule(day, solution="plant", number=7):
    return DailyPuzzle.objects.create(date=day, puzzle_number=number, solution=solution)


# ---------- 400: bad or out-of-range dates ----------

@pytest.mark.parametrize(
    "params",
    [{}, {"date": ""}, {"date": "banana"}, {"date": "2026-13-40"}, {"date": "23-11-2026"}],
    ids=["missing", "empty", "not-a-date", "impossible", "wrong-order"],
)
def test_bad_date_returns_400(params):
    assert get(params).status_code == 400


def test_date_before_launch_returns_400(launch_date):
    response = get({"date": (launch_date - timedelta(days=1)).isoformat()})

    assert response.status_code == 400


def test_date_after_tomorrow_utc_returns_400():
    # Even if it's scheduled: nobody can read more than a day ahead.
    day = utc_today() + timedelta(days=2)
    schedule(day)

    assert get({"date": day.isoformat()}).status_code == 400


def test_tomorrow_utc_is_allowed():
    # Places far ahead of UTC are already on tomorrow.
    day = utc_today() + timedelta(days=1)
    schedule(day)

    assert get({"date": day.isoformat()}).status_code == 200


# ---------- 200 and 404 ----------

def test_scheduled_puzzle_is_returned():
    day = utc_today()
    schedule(day, solution="crane", number=12)

    response = get({"date": day.isoformat()})

    assert response.status_code == 200
    body = response.json()
    assert body["date"] == day.isoformat()
    assert body["puzzle_number"] == 12
    assert body["solution"] == "crane"
    assert "updated_at" in body


def test_unscheduled_date_returns_404_and_saves_nothing():
    response = get({"date": utc_today().isoformat()})

    assert response.status_code == 404
    assert DailyPuzzle.objects.count() == 0
