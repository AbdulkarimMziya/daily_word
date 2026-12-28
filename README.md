<p align="center">
  <img src="media/banner_1.png" alt="Lexio: an ad-free daily word game for iPhone. Every past day still playable." width="100%">
</p>

# Lexio

Lexio is an ad-free daily word game for iPhone: one five-letter word a day, six tries, and every past day still playable. It's a SwiftUI app on top of a small Django REST API. (The code and repo still use the working name `daily_word` / `DailyWord`.)

<p align="center">
  <img src="media/demo.gif" alt="Lexio demo: solving today's word, playing a missed day from the archive, and fair streaks" width="720">
</p>

<p align="center"><a href="media/demo.mp4">Watch the full demo (MP4, 21 s)</a> · <a href="https://daily-word-cy0r.onrender.com/api/health/">API health check</a></p>

## Why I built it

I wanted a Wordle without ads, and one that would let me go back and play the days I'd missed. The free clones I found were full of ads or had no archive. So I built my own.

I also wanted one project that made me build both halves of an app myself: a real backend that's deployed and secured, and a native iOS client that talks to it. I built it one milestone at a time, eight for the backend and eight for the app. Each one had its own branch, tests and pull request, with an AI assistant as my mentor and pair programmer.

It didn't go smoothly. Deploys failed, scoring had bugs, and a secret nearly got committed. The section below covers what broke and how I fixed it.

## What broke

**Backend: deploy couldn't find the Dockerfile.** Render failed with `open Dockerfile: no such file`. The Dockerfile lives in `backend/`, but Render was building from the repo root. Setting Render's Root Directory to `backend` fixed it.

**Backend: every request returned 400 after the first deploy.** The logs showed `HEAD … status=400`. `ALLOWED_HOSTS` didn't include the `onrender.com` host name, so Django rejected every request. I added the host to the production environment.

**Backend: the uptime ping failed with "output too large".** The cron job pinging the API kept failing, even though `/api/health/` only returns 15 bytes. The cron service sent a browser-style `Accept` header, so Django REST Framework returned its whole HTML browsable-API page instead of JSON. The app now sends `Accept: application/json` on every request. Still open: production should only ever return JSON.

**Backend: the admin login worked locally but not in Docker.** The same username and password failed in the Docker Compose stack. Each database (SQLite locally, Postgres in Docker, Neon in production) has its own users, so each one needs its own superuser.

**iOS: duplicate letters scored wrong.** Guessing "eerie" against "perky" lit up too many Es. My scoring counted leftover letters from the guess instead of the answer, and it counted letters that were already green. I rewrote it in two passes (greens first, then yellows from what's left of the answer) and pinned it with table-driven tests.

**iOS: Swift 6 wouldn't let the tests call the engine.** The tests failed with "Call to main actor-isolated instance method". The project isolates everything to the main actor by default, including pure logic. Marking the engine and its types `nonisolated` fixed it.

**iOS: Xcode staged my secrets file.** I'd added `Secrets.xcconfig` (the API key) to Xcode, and Xcode staged it for commit. I caught it in `git status` and unstaged it with `git rm --cached`. Secrets now live only in git-ignored files and Render's environment, and I check `git status` before every commit.

## Features

- **Daily puzzle:** a new word at local midnight, with Wordle's scoring rules (including duplicate letters).
- **Archive:** every day back to puzzle No. 0, grouped by month and filterable by All, Unplayed or Solved.
- **Stats:** games played, win %, current and best streak, this week's results, and the guess distribution.
- **Works offline:** puzzles, the word list and your games are saved on the phone, and the next day's puzzle is downloaded ahead of time.
- **Resume anywhere:** your board is saved after every guess.
- **Fair streaks:** archive games count as played, but they don't build or break a streak.

## Tech stack

| Layer | Tools |
|---|---|
| iOS app | Swift 6, SwiftUI, Observation (`@Observable`), SwiftData, async/await, Swift Testing |
| API | Python 3.14, Django 6.1, Django REST Framework 3.18, pytest |
| Data | PostgreSQL 17 (Neon in production), SQLite for quick local runs |
| Infra | Docker, Docker Compose, Gunicorn, WhiteNoise, Render, cron-job.org uptime ping |

## How it works

```mermaid
flowchart LR
    subgraph iPhone
        V[SwiftUI screens] --> VM[View models]
        VM --> R[PuzzleRepository]
        R --> S[(SwiftData store)]
        R --> C[APIClient]
        VM --> E[WordleEngine]
    end
    C -- "HTTPS" --> API[Django REST API on Render]
    API --> DB[(Postgres on Neon)]
    API -- "first request for a day only" --> NYT[Puzzle source]
```

- **Phone first, server second.** The repository checks the phone before calling the API, then saves what it downloads. After the first launch, the app opens instantly and works offline.
- **Fetch once on the server.** The API stores each day's puzzle the first time it's asked for. Every request after that reads from Postgres.
- **One meaning of "a day".** `YYYY-MM-DD` in the player's time zone is the API's `?date=` and the key of every stored row, so the phone and the server never disagree.
- **Tested without a screen.** Scoring lives in a pure engine, and the game rules live in view models, so both can be tested without any UI.

## Decisions

- **Serve the word list from the API.** It can change without a new app build, and the phone downloads it once.
- **Typed throws (`throws(APIError)`).** The UI can switch over a fixed set of errors and show each one in plain words.
- **Fake only the network in tests.** Storage runs for real in memory, so tests stay fast and close to production.
- **Store days as text, not `Date`.** There's no time zone drift, and the text sorts by date.
- **Keep archive games out of streaks.** A streak means playing each day as it comes.
- **Make Home a hub, not a splash screen.** After a game you land on your result, streak and the countdown to the next word.

## Limitations

- The first launch needs internet. With nothing saved yet, there are no words to check guesses against.
- Puzzles come from an unofficial upstream endpoint that could change without notice.
- The API is open to anyone. A per-IP rate limit is its only protection, which is fine for public, read-only data but wouldn't be for anything private.
- There are no accounts and no sync. Stats live on one phone.
- On Render's free tier, a cold start can still take close to a minute if the ping misses.
- Dark mode only.

## API

| Method | Path | Returns |
|---|---|---|
| `GET` | `/api/health/` | `{"status": "ok"}`, for uptime pings |
| `GET` | `/api/puzzles/?date=YYYY-MM-DD` | `{"date", "puzzle_number", "solution", "updated_at"}` |
| `GET` | `/api/words/` | `{"count", "words"}` |

Every endpoint is a public, read-only GET, rate-limited to 60 requests a minute per IP. Error codes: `400` for a bad or too-early date, `429` when rate-limited, and `502` when the upstream source fails.

## Run it locally

**Backend with SQLite:**
```bash
cd backend
python -m venv venv && source venv/bin/activate
pip install -r requirements.txt
cp .env.example .env          # set SECRET_KEY
python manage.py migrate
python manage.py runserver
```

**Backend with Docker and Postgres:**
```bash
docker compose up --build
docker compose exec web python manage.py createsuperuser
```

**iOS:** open `ios/DailyWord/DailyWord.xcodeproj` and run. There's nothing to set up: the app talks to the public Lexio API. To use your own backend instead, change `API_HOST` in `ios/DailyWord/DailyWord/AppConfig.xcconfig` (the host name only, no `https://`).

**Tests:** run `pytest` in `backend/`, and press ⌘U in Xcode. The iOS tests use a fake network and an in-memory store, so they never touch the internet.

## Acknowledgements

The allowed-guess list comes from [tabatkins/wordle-list](https://github.com/tabatkins/wordle-list). This is a personal learning project, not affiliated with The New York Times.
