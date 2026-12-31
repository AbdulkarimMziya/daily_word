from datetime import date, timedelta

import pytest
from django.core.management import call_command

from puzzles.models import DailyPuzzle
from puzzles.services.schedule import build_schedule, puzzle_number

LAUNCH = date(2026, 1, 1)
WORDS = ["crane", "sauce", "plant", "pious", "adieu"]


# ---------- build_schedule ----------

def test_same_inputs_always_give_the_same_schedule():
    assert build_schedule(WORDS, LAUNCH, 30) == build_schedule(WORDS, LAUNCH, 30)


def test_days_run_one_after_another_from_launch():
    days = [day for day, _ in build_schedule(WORDS, LAUNCH, 12)]
    assert days == [LAUNCH + timedelta(days=i) for i in range(12)]


def test_no_word_repeats_within_a_cycle():
    for start in range(0, 15, 5):
        cycle = [word for _, word in build_schedule(WORDS, LAUNCH, 15)[start:start + 5]]
        assert sorted(cycle) == sorted(WORDS)


def test_no_word_twice_in_a_row_across_cycles():
    words = [word for _, word in build_schedule(WORDS, LAUNCH, 200)]
    assert all(a != b for a, b in zip(words, words[1:]))


def test_file_order_does_not_matter():
    # Sorting first means reordering answers.txt can't reshuffle the schedule.
    assert build_schedule(WORDS, LAUNCH, 10) == build_schedule(list(reversed(WORDS)), LAUNCH, 10)


def test_launch_day_is_puzzle_one():
    assert puzzle_number(LAUNCH, LAUNCH) == 1
    assert puzzle_number(LAUNCH + timedelta(days=364), LAUNCH) == 365


# ---------- schedule_puzzles command ----------

@pytest.mark.django_db
def test_command_saves_launch_day_onwards(launch_date):
    call_command("schedule_puzzles", days_ahead=10)

    first = DailyPuzzle.objects.order_by("date").first()
    assert first.date == launch_date
    assert first.puzzle_number == 1
    assert first.source == DailyPuzzle.Source.LEXIO


@pytest.mark.django_db
def test_running_it_twice_adds_nothing():
    call_command("schedule_puzzles", days_ahead=10)
    count = DailyPuzzle.objects.count()

    call_command("schedule_puzzles", days_ahead=10)

    assert DailyPuzzle.objects.count() == count


@pytest.mark.django_db
def test_saved_days_are_never_changed(launch_date):
    # A word fixed by hand in the admin must survive the next run.
    DailyPuzzle.objects.create(date=launch_date, puzzle_number=1, solution="tweak")

    call_command("schedule_puzzles", days_ahead=10)

    assert DailyPuzzle.objects.get(date=launch_date).solution == "tweak"
