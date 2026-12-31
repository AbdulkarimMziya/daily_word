from datetime import timedelta

from django.conf import settings
from django.utils import timezone
from django.utils.dateparse import parse_date
from rest_framework import status
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import DailyPuzzle
from .serializers import PuzzleSerializer
from .services.answers import load_answers
from .services.words import lists_version, load_words


class HealthView(APIView):
    # The uptime ping and the app's wake-up call both use this.

    def get(self, request):
        return Response({"status": "ok"})


class PuzzleView(APIView):
    """GET /api/puzzles/?date=YYYY-MM-DD: the puzzle for one date.

    400 for a missing, malformed or out-of-range date, 404 when no word is
    scheduled for it, otherwise 200. Only reads the database: schedule_puzzles
    saves the words ahead of time, so a request never waits on anything else.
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
        # Read per request, so tests (and a pre-launch test server) can move launch day.
        launch = settings.LAUNCH_DATE
        if not launch <= day <= latest_puzzle_date:
            return Response(
                {"detail": f"date must be between {launch} and {latest_puzzle_date}"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        puzzle = DailyPuzzle.objects.filter(date=day).first()
        if puzzle is None:
            return Response(
                {"detail": "No puzzle is scheduled for this date."},
                status=status.HTTP_404_NOT_FOUND,
            )
        return Response(PuzzleSerializer(puzzle).data)


class WordsView(APIView):
    """GET /api/words/: every word a player may guess, and the daily answers.

    The app downloads this once and keeps it, so guesses are checked on the phone
    instantly and offline, and practice words are picked there too. Knowing the
    answers doesn't reveal which day gets which word.
    """

    def get(self, request):
        words = load_words()
        return Response({
            # version lets the app tell, cheaply, when it needs to download again.
            "version": lists_version(),
            # count lets the app check the whole list arrived before trusting it.
            "count": len(words),
            "words": words,
            "answers": load_answers(),
        })


class WordsVersionView(APIView):
    """GET /api/words/version/: just the version, so a daily check costs a few bytes."""

    def get(self, request):
        return Response({"version": lists_version()})
