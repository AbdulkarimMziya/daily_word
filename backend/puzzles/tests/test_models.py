from datetime import date

import pytest
from django.db import IntegrityError

from puzzles.models import DailyPuzzle

pytestmark = pytest.mark.django_db


def make_puzzle(**overrides):
    fields = {"date": date(2026, 11, 27), "puzzle_number": 1622, "solution": "plant"}
    return DailyPuzzle.objects.create(**(fields | overrides))


def test_only_one_puzzle_per_date():
    make_puzzle()
    # Enforced by the database, so it still holds when two first requests for a date race.
    with pytest.raises(IntegrityError):
        make_puzzle(solution="crane")


def test_source_defaults_to_nyt_and_fetched_at_is_set():
    puzzle = make_puzzle()

    assert puzzle.source == DailyPuzzle.Source.NYT
    assert puzzle.fetched_at is not None


def test_same_puzzle_number_on_two_dates_is_allowed():
    # NYT has corrected its numbering before, so the number is data, not an identity.
    make_puzzle()
    make_puzzle(date=date(2026, 11, 28))

    assert DailyPuzzle.objects.count() == 2
