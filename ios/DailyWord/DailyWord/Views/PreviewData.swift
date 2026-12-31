#if DEBUG
import Foundation

/// Sample screens for previews: plain values only, no view models or database.
/// The game boards match the Brilliant design (answer FROST).
extension GameScreen {
    private static func scored(_ word: String, _ tiles: [Tile]) -> [BoardCell] {
        zip(word, tiles).map { BoardCell(letter: $0, state: .scored($1)) }
    }

    private static let emptyRow = Array(repeating: BoardCell.empty, count: 5)
    private static let audio = scored("audio", [.grey, .grey, .grey, .grey, .yellow])
    private static let store = scored("store", [.yellow, .yellow, .green, .yellow, .grey])
    private static let forts = scored("forts", [.green, .yellow, .yellow, .yellow, .yellow])
    private static let frost = scored("frost", [.green, .green, .green, .green, .green])
    private static let keys: [Character: Tile] = [
        "a": .grey, "u": .grey, "d": .grey, "i": .grey, "e": .grey,
        "s": .yellow, "t": .yellow, "r": .yellow, "o": .green, "f": .green,
    ]

    static let previewEmpty = GameScreen(
        phase: .playing, subtitle: "#412 · Wed, Dec 16", isArchiveDay: false,
        board: [[.empty, .empty, .empty, .empty, .empty].enumerated().map { $0.offset == 0 ? BoardCell(letter: nil, state: .active) : $0.element }]
            + Array(repeating: emptyRow, count: 5),
        keys: [:], message: nil, result: nil
    )

    static let previewPlaying = GameScreen(
        phase: .playing, subtitle: "#412 · Wed, Dec 16", isArchiveDay: false,
        board: [audio, store, forts,
                [BoardCell(letter: "f", state: .typed), BoardCell(letter: "r", state: .typed), BoardCell(letter: "o", state: .typed),
                 BoardCell(letter: nil, state: .active), .empty],
                emptyRow, emptyRow],
        keys: keys, message: "Not enough letters", result: nil
    )

    static let previewWon = GameScreen(
        phase: .finished, subtitle: "#412 · Wed, Dec 16", isArchiveDay: false,
        board: [audio, store, forts, frost, emptyRow, emptyRow],
        keys: keys, message: nil,
        result: ResultSummary(won: true, guessCount: 4, answer: "FROST", streak: 9, winPercent: 95,
                              distribution: [1, 3, 9, 14, 7, 2], highlightRow: 3, nextPuzzle: .now.addingTimeInterval(6 * 3600 + 744))
    )

    static let previewPractice = GameScreen(
        phase: .finished, subtitle: "Practice · doesn't count toward stats", isArchiveDay: false, isPractice: true,
        board: [audio, store, forts, frost, emptyRow, emptyRow],
        keys: keys, message: nil,
        result: ResultSummary(won: true, guessCount: 4, answer: "FROST", streak: 0, winPercent: 0,
                              distribution: [], highlightRow: nil, nextPuzzle: nil, isPractice: true)
    )

    static let previewLost = GameScreen(
        phase: .finished, subtitle: "Archive · #405 · Wed, Dec 9", isArchiveDay: true,
        board: Array(repeating: audio, count: 6),
        keys: keys, message: "FROST",
        result: ResultSummary(won: false, guessCount: 6, answer: "FROST", streak: 0, winPercent: 90,
                              distribution: [1, 3, 9, 14, 7, 2], highlightRow: nil, nextPuzzle: nil)
    )

    static let previewLoading = GameScreen(
        phase: .loading, subtitle: " ", isArchiveDay: false,
        board: Array(repeating: emptyRow, count: 6), keys: [:], message: nil, result: nil
    )

    static let previewFailed = GameScreen(
        phase: .failed("You're offline. Connect to the internet and try again."), subtitle: " ", isArchiveDay: false,
        board: Array(repeating: emptyRow, count: 6), keys: [:], message: nil, result: nil
    )
}

extension StatsScreen {
    private static func week(_ states: [WeekDay.State]) -> [WeekDay] {
        let letters = ["M", "T", "W", "T", "F", "S", "S"]
        return states.enumerated().map { WeekDay(date: "2026-12-\(14 + $0.offset)", letter: letters[$0.offset], state: $0.element) }
    }

    static let preview = StatsScreen(
        played: 38, winPercent: 95, currentStreak: 9, maxStreak: 15,
        distribution: [1, 3, 9, 14, 7, 2], highlightRow: 3,
        week: week([.won, .won, .won, .future, .future, .future, .future])
    )

    static let previewEmpty = StatsScreen(
        played: 0, winPercent: 0, currentStreak: 0, maxStreak: 0,
        distribution: Array(repeating: 0, count: 6), highlightRow: nil,
        week: week([.missed, .missed, .today, .future, .future, .future, .future])
    )
}

extension ArchiveSection {
    static let preview = [
        ArchiveSection(id: "2027-01", title: "JANUARY 2027", days: [
            ArchiveDay(date: "2027-01-15", puzzleNumber: 18, status: .won, guessCount: 3),
            ArchiveDay(date: "2027-01-14", puzzleNumber: 17, status: .won, guessCount: 5),
            ArchiveDay(date: "2027-01-13", puzzleNumber: 16, status: .lost, guessCount: 6),
            ArchiveDay(date: "2027-01-12", puzzleNumber: 15, status: .notPlayed),
            ArchiveDay(date: "2027-01-11", puzzleNumber: 14, status: .inProgress, guessCount: 2),
        ]),
        ArchiveSection(id: "2026-12", title: "DECEMBER 2026", days: [
            ArchiveDay(date: "2026-12-31", puzzleNumber: 3, status: .won, guessCount: 4),
            ArchiveDay(date: "2026-12-30", puzzleNumber: 2, status: .notPlayed),
        ]),
    ]
}
#endif
