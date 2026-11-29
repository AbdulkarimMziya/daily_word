from django.urls import path

from .views import HealthView, PuzzleView

urlpatterns = [
    path("health/", HealthView.as_view(), name="health"),
    path("puzzles/", PuzzleView.as_view(), name="puzzle"),
]
