import Foundation
import Testing
@testable import DailyWord

@MainActor
struct StartViewModelTests {
    let api = FakeAPI()
    let store: LocalStore
    let model: StartViewModel
    let now: Date

    init() throws {
        let vancouver = TimeZone(identifier: "America/Vancouver")!
        store = LocalStore(container: try LocalStore.makeContainer(inMemory: true))
        model = StartViewModel(repository: PuzzleRepository(api: api, store: store, timeZone: vancouver), store: store, timeZone: vancouver)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = vancouver
        now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 9))!
    }

    @Test func preparingSavesWordsAndTodaysPuzzle() async throws {
        await model.prepare(now: now)
        #expect(model.status == .ready)
        #expect(try store.words() == api.wordList)
        #expect(try store.puzzle(on: "2026-12-16") != nil)
    }

    @Test func noWordsOfflineFails() async {
        api.wordsError = .offline
        await model.prepare(now: now)
        #expect(model.status == .failed(.offline))
    }

    @Test func offlineIsFineOnceEverythingIsSaved() async {
        await model.prepare(now: now)
        api.wordsError = .offline
        api.puzzleError = .offline
        await model.prepare(now: now)
        #expect(model.status == .ready)
    }

    @Test func retryAfterAFailureCanSucceed() async {
        api.puzzleError = .upstream
        await model.prepare(now: now)
        #expect(model.status == .failed(.upstream))

        api.puzzleError = nil
        await model.prepare(now: now)
        #expect(model.status == .ready)
    }
}
