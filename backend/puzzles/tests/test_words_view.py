import pytest
from rest_framework.test import APIClient

from puzzles.services.words import load_words
from puzzles.tests.conftest import TEST_API_KEY

URL = "/api/words/"


@pytest.mark.django_db
def test_returns_every_word_with_a_matching_count():
    client = APIClient()
    client.credentials(HTTP_X_API_KEY=TEST_API_KEY)

    response = client.get(URL)

    assert response.status_code == 200
    body = response.json()
    # The app uses count to check the whole list arrived.
    assert body["count"] == len(body["words"]) == len(load_words())
    assert "crane" in body["words"]


@pytest.mark.django_db
def test_requires_the_api_key():
    # Protected by the project-wide HasAPIKey default, with no line in the view itself.
    response = APIClient().get(URL)

    assert response.status_code == 403
