from django.db import models


class DailyPuzzle(models.Model):
    class Source(models.TextChoices):
        NYT = "nyt", "New York Times"
        CNET = "cnet", "CNET"

    # The date is what the app asks for, so it's the natural key: one row per day.
    date = models.DateField(unique=True)
    
    # Not unique: NYT has corrected its numbering before, and the date already identifies the puzzle.
    puzzle_number = models.PositiveIntegerField()

    # Always exactly 5 letters. The NYT client checks the format before saving;
    # on Postgres this length is also enforced by the column itself.
    solution = models.CharField(max_length=5)
    source = models.CharField(max_length=10, choices=Source.choices, default=Source.NYT)

    # Bumped on every save, including admin fixes, so phones can tell a cached puzzle changed.
    fetched_at = models.DateTimeField(auto_now_add=True)
   
    # Bumped on every save, including admin fixes, so phones can tell a cached puzzle changed.
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-date"]

    def __str__(self):
        return f"{self.date} #{self.puzzle_number}"