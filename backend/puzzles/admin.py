from django.contrib import admin

from .models import DailyPuzzle


# Registered so a wrong answer can be fixed by hand without touching the database.
@admin.register(DailyPuzzle)
class DailyPuzzleAdmin(admin.ModelAdmin):
    list_display = ["date", "puzzle_number", "solution", "source", "updated_at"]
    search_fields = ["solution"]
