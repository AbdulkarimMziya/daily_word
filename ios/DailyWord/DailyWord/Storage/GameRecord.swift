import Foundation
import SwiftData

/// One day's game: the guesses so far and how it ended.
/// Saved after every guess, so closing the app mid-game loses nothing.
@Model
final class GameRecord {
    // One game per day, the same key as PuzzleRecord.
    #Unique<GameRecord>([\.date])

    var date: String
    var guesses: [String]
    var isFinished: Bool
    var isWon: Bool

    var countsTowardStreak: Bool = true

    init(date: String, guesses: [String] = [], isFinished: Bool = false, isWon: Bool = false, countsTowardStreak: Bool = true) {
        self.date = date
        self.guesses = guesses
        self.isFinished = isFinished
        self.isWon = isWon
        self.countsTowardStreak = countsTowardStreak
    }
}
