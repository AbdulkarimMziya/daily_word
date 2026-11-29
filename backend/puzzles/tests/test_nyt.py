from datetime import date
from unittest.mock import patch

import pytest
import requests

from puzzles.services.nyt import FetchError, fetch

DAY = date(2026, 11, 23)

# Patched where nyt.py looks it up, so no test ever reaches the real NYT.
GET = "puzzles.services.nyt.requests.get"


def nyt_payload(**overrides):
    payload = {
        "id": 1234,
        "solution": "crest",
        "print_date": "2026-11-23",
        "days_since_launch": 1618,
        "editor": "Tracy Bennett",
    }
    return payload | overrides


@patch(GET)
def test_returns_clean_puzzle_data(mock_get):
    mock_get.return_value.json.return_value = nyt_payload()

    assert fetch(DAY) == {"solution": "crest", "puzzle_number": 1618, "source": "nyt"}

    # Guards against a bug that always fetches today instead of the requested date.
    url = mock_get.call_args.args[0]
    assert url.endswith("/2026-11-23.json")
    # Without a timeout, a slow NYT would hang the request forever.
    assert "timeout" in mock_get.call_args.kwargs


@patch(GET)
def test_uppercase_solution_is_lowercased(mock_get):
    mock_get.return_value.json.return_value = nyt_payload(solution="CREST")

    assert fetch(DAY)["solution"] == "crest"


@patch(GET)
def test_timeout_raises_fetch_error(mock_get):
    mock_get.side_effect = requests.Timeout

    with pytest.raises(FetchError):
        fetch(DAY)


@patch(GET)
def test_no_connection_raises_fetch_error(mock_get):
    mock_get.side_effect = requests.ConnectionError

    with pytest.raises(FetchError):
        fetch(DAY)


@patch(GET)
def test_server_error_raises_fetch_error(mock_get):
    mock_get.return_value.raise_for_status.side_effect = requests.HTTPError("500 Server Error")

    with pytest.raises(FetchError):
        fetch(DAY)


@patch(GET)
def test_html_instead_of_json_raises_fetch_error(mock_get):
    mock_get.return_value.json.side_effect = requests.JSONDecodeError("Expecting value", "<html>", 0)

    with pytest.raises(FetchError):
        fetch(DAY)


@pytest.mark.parametrize(
    "solution",
    ["Crest!", "cres", "crests", "cr3st", "", None],
    ids=["punctuation", "too-short", "too-long", "digit", "empty", "null"],
)
@patch(GET)
def test_bad_solution_raises_fetch_error(mock_get, solution):
    # Outside data is checked here, before anything can reach the database.
    mock_get.return_value.json.return_value = nyt_payload(solution=solution)

    with pytest.raises(FetchError):
        fetch(DAY)


@patch(GET)
def test_missing_solution_raises_fetch_error(mock_get):
    payload = nyt_payload()
    del payload["solution"]
    mock_get.return_value.json.return_value = payload

    with pytest.raises(FetchError):
        fetch(DAY)


@patch(GET)
def test_wrong_print_date_raises_fetch_error(mock_get):
    # If NYT answers with a different day's puzzle, saving it would file it under the wrong date.
    mock_get.return_value.json.return_value = nyt_payload(print_date="2026-11-24")

    with pytest.raises(FetchError):
        fetch(DAY)
