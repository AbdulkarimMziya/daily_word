import Foundation
import Testing
@testable import DailyWord

@MainActor
struct PracticeTests {
    let api: FakeAPI
    let store: LocalStore
    let game: GameViewModel

    // The picker always takes the first choice, so every test knows the answer.
    init() throws {
        let api = FakeAPI()
        api.wordList = ["crane", "plant", "faces", "pious", "adieu", "stony", "tried", "sauce"]
        api.answerList = ["crane", "plant"]
        let store = LocalStore(container: try LocalStore.makeContainer(inMemory: true))
        self.api = api
        self.store = store
        game = GameViewModel(repository: PuzzleRepository(api: api, store: store), store: store,
                             pickAnswer: { $0.first })
    }

    func play(_ word: String) {
        for letter in word { game.type(letter) }
        game.submit()
    }

    @Test func startsAGameWithNoPuzzle() async {
        await game.loadPractice()
        #expect(game.status == .playing)
        #expect(game.isPractice)
        #expect(game.puzzle == nil)
        #expect(game.answer == "crane")
    }

    @Test func winningSavesNothing() async throws {
        await game.loadPractice()
        play("crane")
        #expect(game.status == .won)
        #expect(try store.allGames().isEmpty)
    }

    @Test func losingRevealsTheAnswer() async {
        await game.loadPractice()
        for word in ["plant", "faces", "pious", "adieu", "stony", "tried"] { play(word) }
        #expect(game.status == .lost)
        #expect(game.message == "CRANE")
    }

    @Test func playAgainGivesANewWordAndAnEmptyBoard() async {
        await game.loadPractice()
        play("crane")
        await game.loadPractice()
        #expect(game.answer == "plant")
        #expect(game.rows.isEmpty)
        #expect(game.status == .playing)
    }

    @Test func offlineWithNoListsShowsTheError() async {
        api.wordsError = .offline
        await game.loadPractice()
        #expect(game.status == .failed(.offline))
    }

    @Test func aDailyGameAfterPracticeIsSavedAgain() async throws {
        await game.loadPractice()
        await game.load(for: .now)
        #expect(!game.isPractice)
        play("crane")
        #expect(try store.allGames().count == 1)
    }
}
