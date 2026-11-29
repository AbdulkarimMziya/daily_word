from rest_framework import serializers

from .models import DailyPuzzle


class PuzzleSerializer(serializers.ModelSerializer):
    """Output only: turns a saved puzzle into the JSON the app reads.

    Nothing comes in through it (the app only sends a date), so it validates
    nothing. The solution is checked in the NYT client, where it enters.
    """

    class Meta:
        model = DailyPuzzle
        # Only what the app needs; updated_at lets phones spot a corrected answer.
        fields = ["date", "puzzle_number", "solution", "updated_at"]
