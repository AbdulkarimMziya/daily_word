import Foundation
import Observation

/// Feeds the stats sheet. Reads finished games from the phone and turns them into Stats.
@Observable
final class StatsViewModel {
    private(set) var stats = Stats()

    private let store: LocalStore
    private let timeZone: TimeZone

    init(store: LocalStore, timeZone: TimeZone = .current) {
        self.store = store
        self.timeZone = timeZone
    }

    /// Recounts from the saved games. Called when the sheet opens, so it's always current.
    func refresh(now: Date = .now) {
        // If the store can't be read, show empty stats rather than an error: nothing is lost.
        let games = (try? store.finishedGames()) ?? []
        let finished = games.map { FinishedGame(date: $0.date, isWon: $0.isWon, guessCount: $0.guesses.count, countsTowardStreak: $0.countsTowardStreak) }
        stats = Stats(games: finished, today: DayKey.string(for: now, in: timeZone))
    }
}
