import pytest
from rest_framework.test import APIClient

from puzzles.services.answers import load_answers
from puzzles.services.words import lists_version, load_words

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


@pytest.mark.django_db
def test_includes_the_answers_all_of_them_allowed_guesses():
    body = APIClient().get(URL).json()

    assert body["answers"] == list(load_answers())
    assert set(body["answers"]) <= set(body["words"])


@pytest.mark.django_db
def test_version_matches_the_small_version_endpoint():
    full = APIClient().get(URL).json()
    small = APIClient().get("/api/words/version/").json()

    assert full["version"] == small["version"] == lists_version()
    assert len(small) == 1, "the version endpoint should stay tiny"


def test_version_changes_when_a_list_changes(monkeypatch):
    before = lists_version()
    lists_version.cache_clear()
    monkeypatch.setattr("puzzles.services.words.load_answers", lambda: ("crane",))
    try:
        assert lists_version() != before
    finally:
        lists_version.cache_clear()

