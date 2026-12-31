import Foundation
import SwiftData

/// Everything the app keeps on the phone. Callers ask for days and words;
/// only this file knows they live in SwiftData.
final class LocalStore {
    let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init(container: ModelContainer) {
        self.container = container
    }

    /// The one place that lists the saved types, so the app and the tests build the same database.
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([PuzzleRecord.self, GameRecord.self, WordListRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    // MARK: Puzzles

    /// The saved puzzle for a "YYYY-MM-DD" day, or nil if it was never downloaded.
    func puzzle(on day: String) throws -> Puzzle? {
        try puzzleRecord(on: day)?.puzzle
    }

    /// Saves a puzzle from the API. Saving the same day again updates that row.
    func save(_ puzzle: Puzzle) throws {
        // Update first rather than leaning on #Unique, so the rule is visible here
        // and the unique key is only a safety net.
        if let existing = try puzzleRecord(on: puzzle.date) {
            existing.update(from: puzzle)
        } else {
            context.insert(PuzzleRecord(puzzle))
        }
        try context.save()
    }

    /// The answers of every saved daily puzzle. Practice skips these so it never
    /// gives away today's or tomorrow's word.
    func savedSolutions() throws -> Set<String> {
        Set(try context.fetch(FetchDescriptor<PuzzleRecord>()).map(\.solution))
    }

    /// Deletes every saved puzzle but keeps the games. They download again when needed.
    func deleteAllPuzzles() throws {
        try context.delete(model: PuzzleRecord.self)
        try context.save()
    }

    private func puzzleRecord(on day: String) throws -> PuzzleRecord? {
        var descriptor = FetchDescriptor<PuzzleRecord>(predicate: #Predicate { $0.date == day })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    // MARK: Games

    /// The game for a day, or nil if it hasn't been started. The caller changes it
    /// directly and then calls save(_:) again.
    func game(on day: String) throws -> GameRecord? {
        var descriptor = FetchDescriptor<GameRecord>(predicate: #Predicate { $0.date == day })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    /// Saves a new game or the changes made to one fetched with game(on:).
    func save(_ game: GameRecord) throws {
        if game.modelContext == nil {
            context.insert(game)
        }
        try context.save()
    }

    /// Finished games, oldest first. Stats are worked out from these.
    func finishedGames() throws -> [GameRecord] {
        let descriptor = FetchDescriptor<GameRecord>(
            predicate: #Predicate { $0.isFinished == true },
            sortBy: [SortDescriptor(\.date)]
        )
        return try context.fetch(descriptor)
    }

    /// Every saved game, finished or not. The archive uses it to mark each day.
    func allGames() throws -> [GameRecord] {
        try context.fetch(FetchDescriptor<GameRecord>(sortBy: [SortDescriptor(\.date)]))
    }

    // MARK: Words

    /// The saved word list, or nil before the first download.
    func words() throws -> Set<String>? {
        guard let record = try wordListRecord() else { return nil }
        return Set(record.words)
    }

    /// Replaces the saved word list, keeping a single row.
    func saveWords(_ words: Set<String>) throws {
        // Sorted so the stored list is the same every time for the same words.
        let list = words.sorted()
        if let existing = try wordListRecord() {
            existing.words = list
            existing.downloadedAt = .now
        } else {
            context.insert(WordListRecord(words: list))
        }
        try context.save()
    }

    /// The saved answers, or nil if there are none yet. A list saved by an older build
    /// has none, which also counts as "download again".
    func answers() throws -> [String]? {
        guard let record = try wordListRecord(), !record.answers.isEmpty else { return nil }
        return record.answers
    }

    /// The version of the saved lists, or nil before the first download.
    func wordListVersion() throws -> String? {
        try wordListRecord()?.version
    }

    /// Replaces both saved lists and their version, keeping a single row.
    func saveWordLists(_ lists: WordLists) throws {
        let words = lists.words.sorted()
        let answers = lists.answers.sorted()
        if let existing = try wordListRecord() {
            existing.words = words
            existing.answers = answers
            existing.version = lists.version
            existing.downloadedAt = .now
        } else {
            context.insert(WordListRecord(words: words, answers: answers, version: lists.version))
        }
        try context.save()
    }

    private func wordListRecord() throws -> WordListRecord? {
        var descriptor = FetchDescriptor<WordListRecord>()
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}
