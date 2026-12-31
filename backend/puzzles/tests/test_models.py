from datetime import date

import pytest
from django.db import IntegrityError

from puzzles.models import DailyPuzzle

pytestmark = pytest.mark.django_db


def make_puzzle(**overrides):
    fields = {"date": date(2026, 11, 27), "puzzle_number": 331, "solution": "plant"}
    return DailyPuzzle.objects.create(**(fields | overrides))


def test_only_one_puzzle_per_date():
    make_puzzle()
    # Enforced by the database, so it still holds if two schedule runs overlap.
    with pytest.raises(IntegrityError):
        make_puzzle(solution="crane")


def test_source_defaults_to_lexio_and_fetched_at_is_set():
    puzzle = make_puzzle()

    assert puzzle.source == DailyPuzzle.Source.LEXIO
    assert puzzle.fetched_at is not None


def test_same_puzzle_number_on_two_dates_is_allowed():
    # The date identifies a puzzle; the number is only for display.
    make_puzzle()
    make_puzzle(date=date(2026, 11, 28))

    assert DailyPuzzle.objects.count() == 2
