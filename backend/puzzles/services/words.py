"""The list of words a player may guess, served by GET /api/words/ with the answers.

It's static for the life of the process: the list lives in data/words.txt next to the
code and only changes with a deploy, which restarts the server. So it's read once and
kept in memory instead of being re-read on every request.
"""

import hashlib
from functools import cache
from pathlib import Path

from .answers import load_answers

# Built from this file's location, not the working directory, so it resolves the same
# way under manage.py, pytest and Gunicorn.
WORDS_FILE = Path(__file__).resolve().parent.parent / "data" / "words.txt"


@cache
def load_words() -> tuple[str, ...]:
    """Every allowed guess, lowercase, in file order.

    The first call reads the file; later calls return the cached result. A tuple rather
    than a list, so no caller can accidentally change the shared cached copy.
    """
    text = WORDS_FILE.read_text(encoding="utf-8")
    # strip() also removes stray spaces and Windows line endings; blank lines are skipped.
    return tuple(line.strip().lower() for line in text.splitlines() if line.strip())


@cache
def lists_version() -> str:
    """A short fingerprint of both word lists. It changes whenever either file changes,
    so the app can ask "has anything changed?" without downloading the lists."""
    digest = hashlib.sha256()
    digest.update("\n".join(load_words()).encode())
    digest.update(b"\0")
    digest.update("\n".join(load_answers()).encode())
    return digest.hexdigest()[:12]
