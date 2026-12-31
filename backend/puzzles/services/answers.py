"""Lexio's daily answers: common words a player can reasonably get, a subset of words.txt."""

from functools import cache
from pathlib import Path

ANSWERS_FILE = Path(__file__).resolve().parent.parent / "data" / "answers.txt"


@cache
def load_answers() -> tuple[str, ...]:
    # Read once per process, like the word list: it only changes with a deploy.
    text = ANSWERS_FILE.read_text(encoding="utf-8")
    return tuple(line.strip().lower() for line in text.splitlines() if line.strip())
