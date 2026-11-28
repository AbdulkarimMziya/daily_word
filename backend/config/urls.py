from django.contrib import admin
from django.urls import include, path

urlpatterns = [
    path("admin/", admin.site.urls),
    # Every endpoint lives under /api/ so the admin and the API never share paths.
    path("api/", include("puzzles.urls")),
]
