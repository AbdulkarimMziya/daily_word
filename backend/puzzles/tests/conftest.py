import pytest
from django.core.cache import cache

TEST_API_KEY = "test-key"


@pytest.fixture(autouse=True)
def api_key(settings):
    # HasAPIKey reads settings.API_KEY on every request, so a test value set here is the one checked.
    settings.API_KEY = TEST_API_KEY
    return TEST_API_KEY


@pytest.fixture(autouse=True)
def clear_throttle_counts():
    # Throttle counts live in the cache; without this, requests from earlier tests could trigger 429s.
    cache.clear()
    yield
    cache.clear()
