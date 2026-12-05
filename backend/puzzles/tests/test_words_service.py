import re
from unittest.mock import patch

import pytest

from puzzles.services import words
from puzzles.services.words import load_words


@pytest.fixture(autouse=True)
def fresh_cache():
    # load_words keeps its result for the life of the process; clear it so each test
    # starts from the same state and patched files can't leak into other tests.
    load_words.cache_clear()
    yield
    load_words.cache_clear()


def test_loads_the_real_list():
    loaded = load_words()

    assert len(loaded) > 10_000
    assert "crane" in loaded
    assert "sauce" in loaded


def test_every_word_is_five_lowercase_letters_with_no_duplicates():
    loaded = load_words()

    # One bad line would make a real word impossible to play, or let junk through.
    assert all(re.fullmatch(r"[a-z]{5}", word) for word in loaded)
    assert len(set(loaded)) == len(loaded)


def test_lines_are_cleaned():
    with patch.object(words, "WORDS_FILE") as fake_file:
        fake_file.read_text.return_value = "crane\n\n  PLANT \r\nsauce\n"

        assert load_words() == ("crane", "plant", "sauce")


def test_the_file_is_read_only_once():
    with patch.object(words, "WORDS_FILE") as fake_file:
        fake_file.read_text.return_value = "crane\n"

        load_words()
        load_words()

    # The second call came from the cache, not the file.
    fake_file.read_text.assert_called_once()
