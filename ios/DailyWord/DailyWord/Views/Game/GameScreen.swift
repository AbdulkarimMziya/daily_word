import Foundation

/// Everything the game screen draws, as plain values. GameView builds it from the
/// view model; GameViewContent only reads it, so every state can be previewed.
struct GameScreen: Equatable {
    enum Phase: Equatable {
        case loading
        case playing
        case finished
        case failed(String)
    }

    var phase: Phase
    /// "#412 · Wed, Dec 16". Empty while loading.
    var subtitle: String
    /// True for a past day opened from the archive.
    var isArchiveDay: Bool
    /// True for a practice game, which isn't saved or counted.
    var isPractice = false
    /// Stats only make sense for today's game: archive days and practice don't change them.
    var showsStats: Bool { !isArchiveDay && !isPractice }
    /// 6 rows of 5 cells.
    var board: [[BoardCell]]
    /// Best colour seen per lowercase letter, for the keyboard.
    var keys: [Character: Tile]
    /// "Not in word list" and friends. Nil when there's nothing to say.
    var message: String?
    /// Set once the game is over.
    var result: ResultSummary?
}

/// One square of the board.
struct BoardCell: Equatable {
    enum State: Equatable {
        case empty
        case typed       // a letter not yet submitted
        case active      // where the next letter goes
        case scored(Tile)
    }

    var letter: Character?
    var state: State

    static let empty = BoardCell(letter: nil, state: .empty)
}

/// What the result card shows at the end of a game.
struct ResultSummary: Equatable {
    var won: Bool
    var guessCount: Int
    var answer: String          // uppercase
    var streak: Int
    var winPercent: Int
    var distribution: [Int]     // index 0 = won in 1
    var highlightRow: Int?      // this game's row, when won
    /// When the next daily word arrives; nil for archive days and practice.
    var nextPuzzle: Date?
    /// Practice shows no stats and offers "Play again".
    var isPractice = false
}
