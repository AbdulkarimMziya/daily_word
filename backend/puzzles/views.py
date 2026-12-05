from datetime import date, timedelta

from django.utils import timezone
from django.utils.dateparse import parse_date
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from .errors import FetchError
from .models import DailyPuzzle
from .serializers import PuzzleSerializer
from .services.nyt import fetch
from .services.words import load_words

# Wordle No. 0 was published on this date; NYT has nothing earlier.
FIRST_PUZZLE_DATE = date(2021, 6, 19)


class HealthView(APIView):
    # Public on purpose: the uptime ping and the app's wake-up call must reach
    # this without a key, even after the default permission requires one.
    permission_classes = [AllowAny]

    def get(self, request):
        return Response({"status": "ok"})


class PuzzleView(APIView):
    """GET /api/puzzles/?date=YYYY-MM-DD: the puzzle for one date.

    400 for a missing, malformed or out-of-range date, 200 from the database or
    after fetching and saving it, 502 when NYT fails (nothing is saved).

    PuzzleView has no permission_classes line, so it uses the default: HasAPIKey.
    """

    def get(self, request):
        raw = request.query_params.get("date", "")
        try:
            day = parse_date(raw)
        except ValueError:
            day = None
        if day is None:
            return Response(
                {"detail": "date must be a real date in YYYY-MM-DD format"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Worked out per request, not at import: "tomorrow" changes every day.
        # The server runs in UTC, and the furthest-ahead time zones are already on tomorrow.
        latest_puzzle_date = timezone.now().date() + timedelta(days=1)
        if not FIRST_PUZZLE_DATE <= day <= latest_puzzle_date:
            return Response(
                {"detail": f"date must be between {FIRST_PUZZLE_DATE} and {latest_puzzle_date}"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Fetch-on-demand: a saved date is answered from the database, so NYT is asked once per date.
        puzzle = DailyPuzzle.objects.filter(date=day).first()
        if puzzle is None:
            try:
                data = fetch(day)
            except FetchError:
                return Response(
                    {"detail": "The puzzle is unavailable right now. Try again soon."},
                    status=status.HTTP_502_BAD_GATEWAY,
                )
            # A request racing for the same new date may have saved it first; this reads that row instead.
            puzzle, _ = DailyPuzzle.objects.get_or_create(date=day, defaults=data)

        return Response(PuzzleSerializer(puzzle).data)


class WordsView(APIView):
    """GET /api/words/: every word a player may guess.

    The app downloads this once and keeps it, so guesses are checked on the phone
    instantly and offline. Locked by the default HasAPIKey permission, like every
    endpoint except health.
    """

    def get(self, request):
        words = load_words()
        # count lets the app check the whole list arrived before trusting it.
        return Response({"count": len(words), "words": words})
