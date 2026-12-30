from django.urls import path

from .views import HealthView, PuzzleView, WordsVersionView, WordsView

urlpatterns = [
    path("health/", HealthView.as_view(), name="health"),
    path("puzzles/", PuzzleView.as_view(), name="puzzle"),
    path("words/", WordsView.as_view(), name="words"),
    path("words/version/", WordsVersionView.as_view(), name="words-version"),
]
