from django.urls import path

from .views import HealthView, PuzzleView, WordsView

urlpatterns = [
    path("health/", HealthView.as_view(), name="health"),
    path("puzzles/", PuzzleView.as_view(), name="puzzle"),
    path("words/", WordsView.as_view(), name="words"),
]
