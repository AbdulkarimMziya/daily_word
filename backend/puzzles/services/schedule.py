"""Which word belongs to which day. Pure functions, so the rules are easy to test."""

import random
from datetime import date, timedelta

# Changing this reshuffles every day that isn't saved yet, so it never changes after launch.
SEED = "lexio"


def puzzle_number(day: date, launch: date) -> int:
    # Lexio #1 is launch day; numbers count days, like a calendar.
    return (day - launch).days + 1


def build_schedule(answers, launch: date, days: int) -> list[tuple[date, str]]:
    """The first `days` days from `launch`, each with its word.

    Works through the answers in shuffled cycles, so no word comes back until every
    other word has been used, and the same inputs always give the same schedule.
    """
    words = sorted(answers)
    schedule = []
    previous = None
    cycle = 0
    while len(schedule) < days:
        order = words[:]
        random.Random(f"{SEED}-{cycle}").shuffle(order)
        # A new cycle mustn't start with the word that just ended the last one.
        if len(order) > 1 and order[0] == previous:
            order[0], order[1] = order[1], order[0]
        for word in order:
            if len(schedule) == days:
                break
            schedule.append((launch + timedelta(days=len(schedule)), word))
        previous = schedule[-1][1]
        cycle += 1
    return schedule
