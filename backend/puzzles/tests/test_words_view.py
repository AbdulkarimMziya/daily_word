import pytest
from rest_framework.test import APIClient

from puzzles.services.words import load_words

URL = "/api/words/"


@pytest.mark.django_db
def test_returns_every_word_with_a_matching_count():
    response = APIClient().get(URL)

    assert response.status_code == 200
    body = response.json()
    # The app uses count to check the whole list arrived.
    assert body["count"] == len(body["words"]) == len(load_words())
    assert "crane" in body["words"]


@pytest.mark.django_db
def test_an_old_app_still_sending_a_key_is_not_refused():
    # Builds from before the key was removed still send X-API-Key; the server ignores it.
    client = APIClient()
    client.credentials(HTTP_X_API_KEY="an-old-key")

    assert client.get(URL).status_code == 200
