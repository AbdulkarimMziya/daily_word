import Foundation
import Testing
@testable import DailyWord

@MainActor
struct PuzzleSourceTests {
    let store: LocalStore
    // A throwaway suite, so the tests never touch the app's real settings.
    let defaults = UserDefaults(suiteName: "PuzzleSourceTests-\(UUID().uuidString)")!

    init() throws {
        store = LocalStore(container: try LocalStore.makeContainer(inMemory: true))
    }

    func puzzle(_ date: String) -> Puzzle {
        Puzzle(date: date, puzzleNumber: 1999, solution: "sauce", updatedAt: Date(timeIntervalSince1970: 1_796_145_163))
    }

    @Test func oldPuzzlesAreClearedButGamesKept() throws {
        try store.save(puzzle("2026-12-29"))
        try store.save(GameRecord(date: "2026-12-28", guesses: ["crane"], isFinished: true, isWon: false))

        PuzzleSource.clearOldPuzzles(in: store, defaults: defaults)

        #expect(try store.puzzle(on: "2026-12-29") == nil)
        #expect(try store.game(on: "2026-12-28") != nil)
        #expect(defaults.string(forKey: PuzzleSource.defaultsKey) == "lexio")
    }

    @Test func itOnlyClearsOnce() throws {
        PuzzleSource.clearOldPuzzles(in: store, defaults: defaults)
        try store.save(puzzle("2026-12-30"))   // a Lexio puzzle saved after the clear

        PuzzleSource.clearOldPuzzles(in: store, defaults: defaults)

        #expect(try store.puzzle(on: "2026-12-30") != nil)
    }
}
