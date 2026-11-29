"""NYT Wordle client: the only code that talks to NYT.

`fetch(day)` either returns `{"solution", "puzzle_number", "source"}` or raises
`FetchError`. Callers never see NYT's raw JSON or its status codes, so a
fallback source can return the same keys without the view changing.
"""

import requests
from ..errors import FetchError

NYT_URL = "https://www.nytimes.com/svc/wordle/v2/{day}.json"


def fetch(day):
    try:
        # Without a timeout, a slow NYT would hold this request open indefinitely.
        response = requests.get(NYT_URL.format(day=day.isoformat()), timeout=5)
        response.raise_for_status()
        data = response.json()
    except requests.RequestException as exc:
        # Timeouts, no connection, 4xx/5xx and non-JSON bodies all land here.
        raise FetchError(f"NYT request failed: {exc}") from exc

    solution = data.get("solution")
    # Check the type first: calling .lower() on None would crash with the wrong error.
    if not isinstance(solution, str):
        raise FetchError("NYT sent no solution")

    solution = solution.lower()
    if not (len(solution) == 5 and solution.isascii() and solution.isalpha()):
        raise FetchError(f"NYT sent an invalid solution: {solution!r}")

    # A different day's puzzle would be saved under the wrong date.
    if data.get("print_date") != day.isoformat():
        raise FetchError(f"NYT sent the puzzle for {data.get('print_date')}, not {day}")

    return {
        "solution": solution,
        "puzzle_number": data["days_since_launch"],
        "source": "nyt",
    }
