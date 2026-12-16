import Foundation
import Testing
@testable import DailyWord

@MainActor
struct GameViewModelTests {
    let api: FakeAPI
    let store: LocalStore
    let game: GameViewModel
    let today: Date

    // FakeAPI's answer is always "sauce". The word list has six non-winning words
    // so a whole losing game can be played.
    init() throws {
        let api = FakeAPI()
        api.wordList = ["crane", "plant", "faces", "pious", "adieu", "stony", "tried", "sauce"]
        let store = LocalStore(container: try LocalStore.makeContainer(inMemory: true))
        let vancouver = TimeZone(identifier: "America/Vancouver")!
        self.api = api
        self.store = store
        game = GameViewModel(repository: PuzzleRepository(api: api, store: store, timeZone: vancouver), store: store)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = vancouver
        today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 12))!
    }

    func play(_ word: String) {
        for letter in word { game.type(letter) }
        game.submit()
    }

    // MARK: Loading

    @Test func loadStartsAnEmptyGame() async {
        await game.load(for: today)
        #expect(game.status == .playing)
        #expect(game.puzzle?.date == "2026-12-15")
        #expect(game.rows.isEmpty)
    }

    @Test func loadFailureShowsTheError() async {
        api.puzzleError = .offline
        await game.load(for: today)
        #expect(game.status == .failed(.offline))
    }

    @Test func resumesAGameInProgress() async throws {
        try store.save(GameRecord(date: "2026-12-15", guesses: ["crane", "plant"]))
        await game.load(for: today)
        #expect(game.rows.map(\.word) == ["crane", "plant"])
        #expect(game.status == .playing)
    }

    @Test func resumesAFinishedGame() async throws {
        try store.save(GameRecord(date: "2026-12-15", guesses: ["crane", "sauce"], isFinished: true, isWon: true))
        await game.load(for: today)
        #expect(game.status == .won)
        #expect(game.rows.count == 2)
    }

    // MARK: Typing

    @Test func typingStopsAtFiveLetters() async {
        await game.load(for: today)
        for letter in "cranes" { game.type(letter) }
        #expect(game.currentGuess == "crane")
    }

    @Test func typingLowercasesAndIgnoresNonLetters() async {
        await game.load(for: today)
        game.type("C")
        game.type("1")
        #expect(game.currentGuess == "c")
    }

    @Test func deleteRemovesTheLastLetter() async {
        await game.load(for: today)
        for letter in "cra" { game.type(letter) }
        game.delete()
        #expect(game.currentGuess == "cr")
    }

    // MARK: Submitting

    @Test func shortGuessShowsAMessageAndUsesNoRow() async {
        await game.load(for: today)
        play("cra")
        #expect(game.message == "Not enough letters")
        #expect(game.rows.isEmpty)
        #expect(game.currentGuess == "cra")
    }

    @Test func unknownWordShowsAMessageAndUsesNoRow() async {
        await game.load(for: today)
        play("zzzzz")
        #expect(game.message == "Not in word list")
        #expect(game.rows.isEmpty)
    }

    @Test func validGuessAddsAScoredRowAndClears() async {
        await game.load(for: today)
        play("crane")
        #expect(game.rows == [GuessRow(word: "crane", tiles: [.yellow, .grey, .yellow, .grey, .green])])
        #expect(game.currentGuess == "")
    }

    @Test func rightWordWinsAndStopsTyping() async {
        await game.load(for: today)
        play("crane")
        play("sauce")
        #expect(game.status == .won)
        game.type("a")
        #expect(game.currentGuess == "")
    }

    @Test func sixMissesLoseAndRevealTheAnswer() async {
        await game.load(for: today)
        for word in ["crane", "plant", "faces", "pious", "adieu", "stony"] { play(word) }
        #expect(game.status == .lost)
        #expect(game.message == "SAUCE")
    }

    @Test func everyGuessIsSaved() async throws {
        await game.load(for: today)
        play("crane")
        #expect(try store.game(on: "2026-12-15")?.guesses == ["crane"])
        play("sauce")
        let saved = try #require(try store.game(on: "2026-12-15"))
        #expect(saved.guesses == ["crane", "sauce"])
        #expect(saved.isFinished && saved.isWon)
    }

    // MARK: Keyboard

    @Test func keyColoursKeepTheBestColourSeen() async {
        await game.load(for: today)
        play("crane")   // a is yellow, r is grey
        #expect(game.keyColours["a"] == .yellow)
        #expect(game.keyColours["r"] == .grey)
        play("faces")   // a is green
        #expect(game.keyColours["a"] == .green)
        play("plant")   // a is yellow again, but the key stays green
        #expect(game.keyColours["a"] == .green)
    }
}
