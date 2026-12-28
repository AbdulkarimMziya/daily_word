import Foundation
import Observation

/// One day of the "This week" row on the stats sheet.
nonisolated struct WeekDay: Equatable, Identifiable {
    enum State: Equatable {
        case won
        case lost
        case missed   // a past day with no finished daily game
        case today    // today, not finished yet
        case future
    }

    let date: String      // "YYYY-MM-DD"
    let letter: String    // "M", "T", ...
    let state: State

    var id: String { date }
}

/// Feeds the stats sheet. Reads finished games from the phone and turns them into Stats.
@Observable
final class StatsViewModel {
    private(set) var stats = Stats()
    /// Monday to Sunday of the current week. Only daily games count, like the streak.
    private(set) var week: [WeekDay] = []

    private let store: LocalStore
    private let timeZone: TimeZone

    init(store: LocalStore, timeZone: TimeZone = .current, now: Date = .now) {
        self.store = store
        self.timeZone = timeZone
        // Counted before the first frame, so Home's streak and bars don't animate in from zero.
        refresh(now: now)
    }

    /// Recounts from the saved games. Called when the sheet opens, so it's always current.
    func refresh(now: Date = .now) {
        // If the store can't be read, show empty stats rather than an error: nothing is lost.
        let games = (try? store.finishedGames()) ?? []
        let finished = games.map { FinishedGame(date: $0.date, isWon: $0.isWon, guessCount: $0.guesses.count, countsTowardStreak: $0.countsTowardStreak) }
        let today = DayKey.string(for: now, in: timeZone)
        stats = Stats(games: finished, today: today)
        week = Self.week(containing: now, today: today, games: finished, timeZone: timeZone)
    }

    private static func week(containing now: Date, today: String, games: [FinishedGame], timeZone: TimeZone) -> [WeekDay] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2   // Monday
        guard let monday = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }

        let daily = Dictionary(games.filter(\.countsTowardStreak).map { ($0.date, $0.isWon) }, uniquingKeysWith: { _, last in last })
        let letters = ["M", "T", "W", "T", "F", "S", "S"]

        return (0..<7).compactMap { offset in
            // Noon, so a daylight-saving change can't move the day.
            guard let day = calendar.date(byAdding: DateComponents(day: offset, hour: 12), to: monday) else { return nil }
            let key = DayKey.string(for: day, in: timeZone)
            let state: WeekDay.State
            if let won = daily[key] {
                state = won ? .won : .lost
            } else if key == today {
                state = .today
            } else if key > today {
                state = .future
            } else {
                state = .missed
            }
            return WeekDay(date: key, letter: letters[offset], state: state)
        }
    }
}
