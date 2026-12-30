from datetime import date

import pytest
from django.core.cache import cache

# Well before any date the tests use, so they don't depend on the real launch day.
TEST_LAUNCH_DATE = date(2026, 1, 1)


@pytest.fixture(autouse=True)
def launch_date(settings):
    # Views and schedule_puzzles read settings.LAUNCH_DATE when they run, so this value wins.
    settings.LAUNCH_DATE = TEST_LAUNCH_DATE
    return TEST_LAUNCH_DATE


@pytest.fixture(autouse=True)
def clear_throttle_counts():
    # Throttle counts live in the cache; without this, requests from earlier tests could trigger 429s.
    cache.clear()
    yield
    cache.clear()
