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
        return try await downloadWordLists().words
    }

    /// The words a puzzle can be, downloaded with the guesses and then read from the phone.
    func answers() async throws(APIError) -> [String] {
        if let saved = try? store.answers() {
            return saved
        }
        return try await downloadWordLists().answers
    }

    /// The answers practice may use: all of them except the saved daily puzzles,
    /// so a practice game never spoils today's or tomorrow's word.
    func practiceAnswers() async throws(APIError) -> [String] {
        let answers = try await answers()
        let daily = (try? store.savedSolutions()) ?? []
        return answers.filter { !daily.contains($0) }
    }

    /// Downloads the lists again only when the server's version differs from the saved one.
    /// Called on launch; any failure just means the saved lists stay until next time.
    func refreshWordListsIfChanged() async {
        guard let latest = try? await api.wordsVersion() else { return }
        guard (try? store.wordListVersion()) != latest else { return }
        _ = try? await downloadWordLists()
    }

    private func downloadWordLists() async throws(APIError) -> WordLists {
        let lists = try await api.wordLists()
        // A failed save only costs a download next time, so the player still gets the lists.
        try? store.saveWordLists(lists)
        return lists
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
