import Foundation
import Observation

/// Everything the game screen shows, and what each tap does.
/// so every rule can be tested without a screen.
@Observable
final class GameViewModel {
    enum Status: Equatable {
        case loading
        case playing
        case won
        case lost
        case failed(APIError)   // the puzzle or word list couldn't be loaded
    }

    static let maxGuesses = 6

    private(set) var status: Status = .loading
    private(set) var puzzle: Puzzle?
    private(set) var rows: [GuessRow] = []
    private(set) var currentGuess = ""
    /// Short feedback under the board, like "Not in word list". Nil when there's nothing to say.
    private(set) var message: String?
    /// The best colour seen so far for each letter, for colouring the keyboard.
    private(set) var keyColours: [Character: Tile] = [:]

    var isFinished: Bool { status == .won || status == .lost }

    private let repository: PuzzleRepository
    private let store: LocalStore
    private let timeZone: TimeZone
    /// Today's key when the game was loaded, to tell today's puzzle from an archive day.
    @ObservationIgnored private var todayKey = ""
    // Not shown on screen, so changes to them shouldn't redraw anything.
    @ObservationIgnored private var engine: WordleEngine?
    @ObservationIgnored private var record: GameRecord?

    init(repository: PuzzleRepository, store: LocalStore, timeZone: TimeZone = .current) {
        self.repository = repository
        self.store = store
        self.timeZone = timeZone
    }

    /// Loads the puzzle for the day `date` falls on and restores any game already
    /// started that day. Today by default; the archive (I6) passes older dates.
    func load(for date: Date = .now, now: Date = .now) async {
        todayKey = DayKey.string(for: now, in: timeZone)
        status = .loading
        rows = []
        currentGuess = ""
        message = nil
        keyColours = [:]

        do throws(APIError) {
            let puzzle = try await repository.puzzle(for: date)
            let words = try await repository.words()
            self.puzzle = puzzle
            engine = WordleEngine(words: words)
        } catch {
            status = .failed(error)
            return
        }
        restoreSavedGame()
    }

    /// Adds a letter, unless the row is full or the game is over.
    func type(_ letter: Character) {
        guard status == .playing, currentGuess.count < 5, letter.isLetter else { return }
        currentGuess.append(Character(letter.lowercased()))
        message = nil
    }

    func delete() {
        guard status == .playing, !currentGuess.isEmpty else { return }
        currentGuess.removeLast()
        message = nil
    }

    /// Plays the current guess. A guess that's too short or not a word only shows a
    /// message: it doesn't use up one of the six rows.
    func submit() {
        guard status == .playing, let engine, let puzzle else { return }

        switch engine.check(currentGuess) {
        case .tooShort:
            message = "Not enough letters"
            return
        case .notAWord:
            message = "Not in word list"
            return
        case .ok:
            break
        }

        addRow(currentGuess.lowercased(), answer: puzzle.solution, engine: engine)
        currentGuess = ""

        if rows.last?.tiles.allSatisfy({ $0 == .green }) == true {
            status = .won
        } else if rows.count == Self.maxGuesses {
            status = .lost
            message = puzzle.solution.uppercased()
        }
        save()
    }

    // MARK: Private

    private func addRow(_ word: String, answer: String, engine: WordleEngine) {
        let tiles = engine.score(word, answer: answer)
        rows.append(GuessRow(word: word, tiles: tiles))

        for (letter, tile) in zip(word, tiles) {
            // A letter only ever gets better: once green on the keyboard, it stays green.
            if rank(tile) > rank(keyColours[letter]) {
                keyColours[letter] = tile
            }
        }
    }

    private func rank(_ tile: Tile?) -> Int {
        switch tile {
        case .green?: 3
        case .yellow?: 2
        case .grey?: 1
        case nil: 0
        }
    }

    /// Rebuilds the board from a saved game, so closing the app mid-game loses nothing.
    private func restoreSavedGame() {
        guard let puzzle, let engine else { return }
        record = try? store.game(on: puzzle.date)

        for word in record?.guesses ?? [] {
            addRow(word, answer: puzzle.solution, engine: engine)
        }

        if record?.isWon == true {
            status = .won
        } else if record?.isFinished == true {
            status = .lost
            message = puzzle.solution.uppercased()
        } else {
            status = .playing
        }
    }

    /// Saved after every guess. A failed save doesn't stop the game: the board on screen
    /// is still right, and the next guess tries to save again.
    private func save() {
        guard let puzzle else { return }
        let game = record ?? GameRecord(date: puzzle.date, countsTowardStreak: puzzle.date == todayKey)
        game.guesses = rows.map(\.word)
        game.isFinished = isFinished
        game.isWon = status == .won
        try? store.save(game)
        record = game
    }
}
