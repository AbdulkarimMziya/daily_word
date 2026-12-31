import Foundation
import Observation

/// Feeds the archive screen: every day from Lexio #1 to today, newest first,
/// each marked with how it went. Opening a day reuses GameViewModel.load(for:).
@Observable
final class ArchiveViewModel {
    /// Lexio #1. Must match LAUNCH_DATE on the backend: the server refuses earlier days,
    /// and both sides count puzzle numbers from here.
    static let launchDay = "2026-12-29"

    private(set) var days: [ArchiveDay] = []

    private let store: LocalStore
    private let timeZone: TimeZone
    /// Where the list starts. Only tests pass anything but launchDay, so they can use fixed dates.
    private let firstDay: String

    init(store: LocalStore, timeZone: TimeZone = .current, firstDay: String = ArchiveViewModel.launchDay) {
        self.store = store
        self.timeZone = timeZone
        self.firstDay = firstDay
    }

    /// Rebuilds the list. Called when the screen opens, so a game just played shows up.
    func refresh(now: Date = .now) {
        let today = DayKey.string(for: now, in: timeZone)
        // Before launch there's nothing to list. first...last would also crash if first came after last.
        guard let first = DayKey.number(for: firstDay), let last = DayKey.number(for: today), first <= last else {
            days = []
            return
        }

        // If the store can't be read, every day shows as not played rather than an error.
        var gameByDay: [String: GameRecord] = [:]
        for game in (try? store.allGames()) ?? [] {
            gameByDay[game.date] = game
        }

        // The puzzle number is days since launch + 1, the same sum the server does,
        // so no download is needed to show it.
        days = (first...last).reversed().map { number in
            let key = DayKey.key(forNumber: number)
            let game = gameByDay[key]
            return ArchiveDay(date: key, puzzleNumber: number - first + 1, status: status(of: game), guessCount: game?.guesses.count ?? 0)
        }
    }

    /// The moment to pass to GameViewModel.load(for:) to open this day.
    func date(for day: ArchiveDay) -> Date? {
        DayKey.date(for: day.date, in: timeZone)
    }

    /// The days that pass `filter`, grouped by month, newest month first.
    func sections(_ filter: ArchiveFilter) -> [ArchiveSection] {
        var sections: [ArchiveSection] = []
        for day in days where filter.includes(day.status) {
            let month = String(day.date.prefix(7))   // "2026-12"
            if sections.last?.id == month {
                sections[sections.count - 1].days.append(day)
            } else {
                sections.append(ArchiveSection(id: month, title: Self.monthTitle(month), days: [day]))
            }
        }
        return sections
    }

    /// "2026-12" → "DECEMBER 2026". English on purpose: the rest of the app is too.
    private static func monthTitle(_ month: String) -> String {
        let parts = month.split(separator: "-")
        guard parts.count == 2, let number = Int(parts[1]), (1...12).contains(number) else { return month }
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return "\(calendar.monthSymbols[number - 1].uppercased()) \(parts[0])"
    }

    private func status(of game: GameRecord?) -> ArchiveDay.Status {
        guard let game else { return .notPlayed }
        if game.isWon { return .won }
        if game.isFinished { return .lost }
        return .inProgress
    }
}
