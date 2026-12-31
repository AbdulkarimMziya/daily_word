from django.db import models


class DailyPuzzle(models.Model):
    class Source(models.TextChoices):
        # Kept as a field so a future source (a special event, a hand-picked day) can be told apart.
        LEXIO = "lexio", "Lexio schedule"

    # The date is what the app asks for, so it's the natural key: one row per day.
    date = models.DateField(unique=True)
    
    # Days since launch + 1. Not unique: the date already identifies the puzzle.
    puzzle_number = models.PositiveIntegerField()

    # Always exactly 5 letters: words come from answers.txt, which the tests check.
    # On Postgres the length is also enforced by the column itself.
    solution = models.CharField(max_length=5)
    source = models.CharField(max_length=10, choices=Source.choices, default=Source.LEXIO)
    # When the row was created by schedule_puzzles.
    fetched_at = models.DateTimeField(auto_now_add=True)
    # Bumped on every save, including admin fixes, so phones can tell a cached puzzle changed.
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-date"]

    def __str__(self):
        return f"{self.date} #{self.puzzle_number}"