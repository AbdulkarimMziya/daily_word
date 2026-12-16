/// One finished game, reduced to what the stats need.
nonisolated struct FinishedGame: Equatable {
    let date: String      // "YYYY-MM-DD"
    let isWon: Bool
    let guessCount: Int
    var countsTowardStreak = true
}

/// The numbers on the stats sheet. Plain values worked out from finished games,
/// so the rules (especially streaks) can be tested without a database.
nonisolated struct Stats: Equatable {
    var played = 0
    var wins = 0
    var currentStreak = 0
    var maxStreak = 0
    /// Wins by number of guesses: index 0 is "won in 1", index 5 is "won in 6".
    var distribution = Array(repeating: 0, count: 6)

    var winPercent: Int {
        guard played > 0 else { return 0 }
        return Int((Double(wins) / Double(played) * 100).rounded())
    }

    init() {}

    /// `games` must be oldest first. `today` is today's "YYYY-MM-DD".
    init(games: [FinishedGame], today: String) {
        var streak = 0
        var lastWinDay: Int?

        for game in games {
            played += 1
            if game.isWon {
                wins += 1
                if (1...6).contains(game.guessCount) {
                    distribution[game.guessCount - 1] += 1
                }
            }

            // Archive games count as played, but a streak is about playing each day as it
            // comes, so they neither build nor break one.
            guard game.countsTowardStreak else { continue }

            guard game.isWon else {
                // A loss ends the run.
                streak = 0
                lastWinDay = nil
                continue
            }
            guard let day = DayKey.number(for: game.date) else { continue }
            // A streak only grows on the very next day; skipping a day starts over.
            if let lastWinDay, day == lastWinDay + 1 {
                streak += 1
            } else {
                streak = 1
            }
            lastWinDay = day
            maxStreak = max(maxStreak, streak)
        }

        // The streak is still alive if the last win was today, or yesterday and today
        // hasn't been played yet. Any older and a day was missed.
        if let lastWinDay, let todayNumber = DayKey.number(for: today), todayNumber - lastWinDay <= 1 {
            currentStreak = streak
        }
    }
}
