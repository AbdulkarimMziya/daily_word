from django.urls import path

from .views import HealthView

# Namespaced so names stay unique as the project grows: reverse("puzzles:health").
app_name = "puzzles"

urlpatterns = [
    path("health/", HealthView.as_view(), name="health"),
]
