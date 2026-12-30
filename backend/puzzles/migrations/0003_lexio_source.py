from django.db import migrations, models


def delete_fetched_puzzles(apps, schema_editor):
    # Rows fetched from NYT before Lexio had its own schedule. Nothing has shipped
    # yet, so no player loses a game, and launch day starts the archive afresh.
    DailyPuzzle = apps.get_model("puzzles", "DailyPuzzle")
    DailyPuzzle.objects.exclude(source="lexio").delete()


class Migration(migrations.Migration):
    dependencies = [
        ("puzzles", "0002_dailypuzzle_updated_at"),
    ]

    operations = [
        migrations.AlterField(
            model_name="dailypuzzle",
            name="source",
            field=models.CharField(choices=[("lexio", "Lexio schedule")], default="lexio", max_length=10),
        ),
        migrations.RunPython(delete_fetched_puzzles, migrations.RunPython.noop),
    ]
