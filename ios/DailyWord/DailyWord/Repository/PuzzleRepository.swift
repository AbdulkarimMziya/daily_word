import Foundation

/// Decides where puzzles and words come from: the phone first, the server second,
/// then saves what was downloaded. The screens only ever talk to this.
final class PuzzleRepository {
    private let api: any PuzzleAPI
    private let store: LocalStore
    /// The one place "which day is it?" is decided, so lookups and downloads always match.
    private let timeZone: TimeZone

    init(api: any PuzzleAPI, store: LocalStore, timeZone: TimeZone = .current) {
        self.api = api
        self.store = store
        self.timeZone = timeZone
    }

    /// The puzzle for the day `date` falls on, from the phone if it's saved.
    func puzzle(for date: Date) async throws(APIError) -> Puzzle {
        let day = DayKey.string(for: date, in: timeZone)
        // A store that can't be read counts as "not saved": the network can still help.
        if let saved = try? store.puzzle(on: day) {
            return saved
        }
        let puzzle = try await api.puzzle(on: day)
        // A failed save only costs a download next time, so the player still gets the puzzle.
        try? store.save(puzzle)
        return puzzle
    }

    /// Every allowed guess, downloaded once and then read from the phone.
    func words() async throws(APIError) -> Set<String> {
        if let saved = try? store.words() {
            return saved
        }
        let words = try await api.words()
        try? store.saveWords(words)
        return words
    }

    /// Saves tomorrow's puzzle ahead of time so the next day opens offline.
    func prefetchTomorrow(from now: Date = .now) async {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) else { return }
        // Tomorrow may not be published yet. That's fine: the next launch tries again.
        _ = try? await puzzle(for: tomorrow)
    }

    /// Pings the server so a sleeping Render service starts waking before it's needed.
    /// The answer doesn't matter, only that the request was made.
    func wakeServer() async {
        try? await api.health()
    }
}
