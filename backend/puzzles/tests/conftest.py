import pytest
from django.core.cache import cache

@pytest.fixture(autouse=True)
def clear_throttle_counts():
    # Throttle counts live in the cache; without this, requests from earlier tests could trigger 429s.
    cache.clear()
    yield
    cache.clear()
