import Foundation
import Testing
@testable import DailyWord

/// Stands in for the server: counts every call and fails on demand.
final class FakeAPI: PuzzleAPI {
    var puzzleError: APIError?
    var wordsError: APIError?
    var healthError: APIError?
    var versionError: APIError?
    var wordList: Set<String> = ["crane", "sauce"]
    var answerList = ["sauce"]
    var version = "v1"
    private(set) var puzzleDays: [String] = []
    private(set) var wordsCalls = 0
    private(set) var versionCalls = 0
    private(set) var healthCalls = 0

    func puzzle(on day: String) async throws(APIError) -> Puzzle {
        puzzleDays.append(day)
        if let puzzleError { throw puzzleError }
        return Puzzle(date: day, puzzleNumber: 1991, solution: "sauce", updatedAt: Date(timeIntervalSince1970: 1_796_145_163))
    }

    func wordLists() async throws(APIError) -> WordLists {
        wordsCalls += 1
        if let wordsError { throw wordsError }
        return WordLists(version: version, words: wordList, answers: answerList)
    }

    func wordsVersion() async throws(APIError) -> String {
        versionCalls += 1
        if let versionError { throw versionError }
        return version
    }

    func health() async throws(APIError) {
        healthCalls += 1
        if let healthError { throw healthError }
    }
}

// The store uses the main context, so the tests run on the main actor too.
@MainActor
struct PuzzleRepositoryTests {
    let vancouver = TimeZone(identifier: "America/Vancouver")!
    let api: FakeAPI
    let store: LocalStore
    let repository: PuzzleRepository

    // A fresh fake and an empty in-memory database for every test.
    init() throws {
        let api = FakeAPI()
        let store = LocalStore(container: try LocalStore.makeContainer(inMemory: true))
        self.api = api
        self.store = store
        repository = PuzzleRepository(api: api, store: store, timeZone: TimeZone(identifier: "America/Vancouver")!)
    }

    func vancouverDate(_ day: Int, hour: Int, minute: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = vancouver
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    // MARK: Puzzles

    @Test func firstCallDownloadsAndSaves() async throws {
        let puzzle = try await repository.puzzle(for: vancouverDate(10, hour: 12))
        #expect(puzzle.date == "2026-12-10")
        #expect(api.puzzleDays == ["2026-12-10"])
        #expect(try store.puzzle(on: "2026-12-10") == puzzle)
    }

    @Test func secondCallForTheSameDayUsesThePhone() async throws {
        _ = try await repository.puzzle(for: vancouverDate(10, hour: 9))
        _ = try await repository.puzzle(for: vancouverDate(10, hour: 20))
        #expect(api.puzzleDays.count == 1)
    }

    @Test func offlineStillWorksWhenSaved() async throws {
        _ = try await repository.puzzle(for: vancouverDate(10, hour: 12))
        api.puzzleError = .offline
        let puzzle = try await repository.puzzle(for: vancouverDate(10, hour: 12))
        #expect(puzzle.solution == "sauce")
    }

    @Test func offlineWithNothingSavedThrows() async {
        api.puzzleError = .offline
        await #expect(throws: APIError.offline) {
            try await repository.puzzle(for: vancouverDate(10, hour: 12))
        }
    }

    @Test func apiErrorPassesThroughAndNothingIsSaved() async throws {
        api.puzzleError = .forbidden
        await #expect(throws: APIError.forbidden) {
            try await repository.puzzle(for: vancouverDate(10, hour: 12))
        }
        #expect(try store.puzzle(on: "2026-12-10") == nil)
    }

    // 11:30 pm on 10 Dec in Vancouver is already 11 Dec in UTC. The player is still on the 10th.
    @Test func dayIsDecidedInLocalTime() async throws {
        let puzzle = try await repository.puzzle(for: vancouverDate(10, hour: 23, minute: 30))
        #expect(puzzle.date == "2026-12-10")
        #expect(DayKey.string(for: vancouverDate(10, hour: 23, minute: 30), in: TimeZone(identifier: "UTC")!) == "2026-12-11")
    }

    // MARK: Words

    @Test func wordsDownloadOnce() async throws {
        let first = try await repository.words()
        let second = try await repository.words()
        #expect(first == ["crane", "sauce"])
        #expect(second == first)
        #expect(api.wordsCalls == 1)
    }

    @Test func offlineWithNoWordsSavedThrows() async {
        api.wordsError = .offline
        await #expect(throws: APIError.offline) {
            try await repository.words()
        }
    }

    // MARK: Background jobs

    @Test func prefetchSavesTomorrowInLocalTime() async throws {
        // 9 pm on the 10th in Vancouver: tomorrow is the 11th here, though UTC is already on the 11th.
        await repository.prefetchTomorrow(from: vancouverDate(10, hour: 21))
        #expect(api.puzzleDays == ["2026-12-11"])
        #expect(try store.puzzle(on: "2026-12-11") != nil)
    }

    @Test func prefetchIgnoresErrors() async throws {
        api.puzzleError = .upstream
        await repository.prefetchTomorrow(from: vancouverDate(10, hour: 21))
        #expect(try store.puzzle(on: "2026-12-11") == nil)
    }

    @Test func wakeServerPingsOnceAndIgnoresErrors() async {
        api.healthError = .offline
        await repository.wakeServer()
        #expect(api.healthCalls == 1)
    }

    // MARK: Answers and practice

    @Test func wordsAndAnswersShareOneDownload() async throws {
        _ = try await repository.words()
        let answers = try await repository.answers()
        #expect(answers == ["sauce"])
        #expect(api.wordsCalls == 1)
    }

    @Test func practiceSkipsSavedDailyAnswers() async throws {
        api.answerList = ["crane", "sauce"]
        _ = try await repository.puzzle(for: vancouverDate(10, hour: 12))   // FakeAPI's answer is "sauce"
        #expect(try await repository.practiceAnswers() == ["crane"])
    }

    // MARK: Version check

    @Test func sameVersionDownloadsNothing() async throws {
        _ = try await repository.words()
        await repository.refreshWordListsIfChanged()
        #expect(api.versionCalls == 1)
        #expect(api.wordsCalls == 1)
    }

    @Test func newVersionDownloadsTheLists() async throws {
        _ = try await repository.words()
        api.version = "v2"
        api.wordList = ["crane", "sauce", "plant"]
        await repository.refreshWordListsIfChanged()
        #expect(api.wordsCalls == 2)
        #expect(try store.words() == ["crane", "sauce", "plant"])
        #expect(try store.wordListVersion() == "v2")
    }

    @Test func listSavedByAnOlderBuildIsReplaced() async throws {
        try store.saveWords(["crane", "sauce"])   // no answers, no version
        await repository.refreshWordListsIfChanged()
        #expect(try store.answers() == ["sauce"])
    }

    @Test func versionCheckIgnoresErrors() async throws {
        _ = try await repository.words()
        api.versionError = .offline
        await repository.refreshWordListsIfChanged()
        #expect(try store.words() == ["crane", "sauce"])
    }
}
