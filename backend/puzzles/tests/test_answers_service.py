import re

from puzzles.services.answers import load_answers
from puzzles.services.words import load_words


def test_answers_are_clean_five_letter_words():
    answers = load_answers()
    assert all(re.fullmatch(r"[a-z]{5}", word) for word in answers)
    assert len(set(answers)) == len(answers), "duplicate answer"


def test_every_answer_is_an_allowed_guess():
    # Otherwise a player could type the right answer and be told it isn't a word.
    allowed = set(load_words())
    assert [word for word in load_answers() if word not in allowed] == []


def test_enough_answers_for_years_without_a_repeat():
    assert len(load_answers()) >= 2000
