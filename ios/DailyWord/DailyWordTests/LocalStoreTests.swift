import Foundation
import SwiftData
import Testing
@testable import DailyWord

// LocalStore uses the container's main context, so the tests run on the main actor too.
@MainActor
struct LocalStoreTests {
    // A fresh in-memory database for every test: nothing touches the disk
    // and no test sees another test's rows.
    let store: LocalStore

    init() throws {
        store = LocalStore(container: try LocalStore.makeContainer(inMemory: true))
    }

    func puzzle(_ date: String, number: Int = 1991, solution: String = "sauce") -> Puzzle {
        Puzzle(date: date, puzzleNumber: number, solution: solution, updatedAt: Date(timeIntervalSince1970: 1_796_145_163))
    }

    func count<T: PersistentModel>(_ type: T.Type) throws -> Int {
        try store.container.mainContext.fetchCount(FetchDescriptor<T>())
    }

    // MARK: Puzzles

    @Test func savedPuzzleComesBack() throws {
        try store.save(puzzle("2026-12-01"))
        #expect(try store.puzzle(on: "2026-12-01") == puzzle("2026-12-01"))
    }

    @Test func missingDayIsNil() throws {
        try store.save(puzzle("2026-12-01"))
        #expect(try store.puzzle(on: "2026-12-02") == nil)
    }

    @Test func savingSameDayTwiceUpdatesOneRow() throws {
        try store.save(puzzle("2026-12-01", solution: "sauce"))
        try store.save(puzzle("2026-12-01", solution: "crane"))
        #expect(try count(PuzzleRecord.self) == 1)
        #expect(try store.puzzle(on: "2026-12-01")?.solution == "crane")
    }

    @Test func differentDaysAreDifferentRows() throws {
        try store.save(puzzle("2026-12-01"))
        try store.save(puzzle("2026-12-02", number: 1992))
        #expect(try count(PuzzleRecord.self) == 2)
    }

    // MARK: Games

    @Test func gameSurvivesASave() throws {
        let game = GameRecord(date: "2026-12-01")
        game.guesses = ["crane", "sauce"]
        game.isFinished = true
        game.isWon = true
        try store.save(game)

        // A second context reads from the database itself, not the first context's
        // in-memory copy, so this proves the save really happened.
        let fresh = ModelContext(store.container)
        let saved = try fresh.fetch(FetchDescriptor<GameRecord>()).first
        #expect(saved?.guesses == ["crane", "sauce"])
        #expect(saved?.isWon == true)
    }

    @Test func changingAFetchedGameKeepsOneRow() throws {
        try store.save(GameRecord(date: "2026-12-01", guesses: ["crane"]))
        let game = try #require(try store.game(on: "2026-12-01"))
        game.guesses.append("sauce")
        try store.save(game)
        #expect(try count(GameRecord.self) == 1)
        #expect(try store.game(on: "2026-12-01")?.guesses == ["crane", "sauce"])
    }

    @Test func unstartedDayHasNoGame() throws {
        #expect(try store.game(on: "2026-12-01") == nil)
    }

    @Test func finishedGamesSkipsGamesInProgressOldestFirst() throws {
        try store.save(GameRecord(date: "2026-12-03", guesses: ["crane"], isFinished: true, isWon: true))
        try store.save(GameRecord(date: "2026-12-02", guesses: ["crane"]))
        try store.save(GameRecord(date: "2026-12-01", guesses: ["crane"], isFinished: true, isWon: false))
        let dates = try store.finishedGames().map(\.date)
        #expect(dates == ["2026-12-01", "2026-12-03"])
    }

    // MARK: Words

    @Test func noWordsBeforeFirstDownload() throws {
        #expect(try store.words() == nil)
    }

    @Test func wordsComeBackAsTheSameSet() throws {
        try store.saveWords(["crane", "sauce", "aahed"])
        #expect(try store.words() == ["aahed", "crane", "sauce"])
    }

    @Test func savingWordsAgainReplacesTheList() throws {
        try store.saveWords(["crane", "sauce"])
        try store.saveWords(["plant"])
        #expect(try count(WordListRecord.self) == 1)
        #expect(try store.words() == ["plant"])
    }

    @Test func wordListsComeBackWithAnswersAndVersion() throws {
        try store.saveWordLists(WordLists(version: "abc", words: ["crane", "sauce"], answers: ["sauce"]))
        #expect(try store.words() == ["crane", "sauce"])
        #expect(try store.answers() == ["sauce"])
        #expect(try store.wordListVersion() == "abc")
        #expect(try count(WordListRecord.self) == 1)
    }

    @Test func noAnswersCountsAsNotSaved() throws {
        try store.saveWords(["crane", "sauce"])
        #expect(try store.answers() == nil)
    }

    @Test func savedSolutionsListsEveryDailyAnswer() throws {
        try store.save(puzzle("2026-12-01", solution: "sauce"))
        try store.save(puzzle("2026-12-02", solution: "crane"))
        #expect(try store.savedSolutions() == ["sauce", "crane"])
    }
}
