from datetime import timedelta

from django.conf import settings
from django.core.management.base import BaseCommand
from django.utils import timezone

from puzzles.models import DailyPuzzle
from puzzles.services.answers import load_answers
from puzzles.services.schedule import build_schedule, puzzle_number


class Command(BaseCommand):
    help = (
        "Saves Lexio's daily words from launch day until a set number of days ahead. "
        "Safe to run any time: days already saved are never changed."
    )

    def add_arguments(self, parser):
        parser.add_argument("--days-ahead", type=int, default=730,
                            help="How far past today (or past launch, if that's later) to schedule.")

    def handle(self, *args, days_ahead, **options):
        launch = settings.LAUNCH_DATE
        last = max(launch, timezone.now().date()) + timedelta(days=days_ahead)
        plan = build_schedule(load_answers(), launch, (last - launch).days + 1)

        saved = set(DailyPuzzle.objects.filter(date__gte=launch).values_list("date", flat=True))
        new = [
            DailyPuzzle(date=day, puzzle_number=puzzle_number(day, launch), solution=word,
                        source=DailyPuzzle.Source.LEXIO)
            for day, word in plan
            if day not in saved
        ]
        # One query for the whole batch; ignore_conflicts makes a race with another run harmless.
        DailyPuzzle.objects.bulk_create(new, ignore_conflicts=True)
        self.stdout.write(f"Scheduled {len(new)} new days up to {last}; {len(saved)} were already saved.")
