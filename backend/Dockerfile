FROM python:3.14-slim

# No .pyc files in the image; logs reach Render as they happen instead of being buffered.
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1

WORKDIR /app

# Requirements first, so editing code reuses this cached layer and only new packages reinstall.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

# Bake the admin's CSS and JS into the image. Settings refuse to load without these
# variables, so throwaway values are passed for this one command only.
RUN SECRET_KEY=build API_KEY=build DATABASE_URL=sqlite:////tmp/build.db \
    python manage.py collectstatic --noinput

EXPOSE 8000

# Migrate first so a fresh database has its tables. Render sets PORT; 8000 is the local fallback.
# Two workers fit the free plan's memory and let two requests run at once.
CMD python manage.py migrate --noinput && \
    gunicorn config.wsgi:application --bind 0.0.0.0:${PORT:-8000} --workers 2
