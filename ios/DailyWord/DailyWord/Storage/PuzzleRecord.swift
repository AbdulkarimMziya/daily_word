import Foundation
import SwiftData

/// A puzzle saved on the phone, so a day only has to be downloaded once
/// and can still be played offline later.
@Model
final class PuzzleRecord {
    // One row per day. The date string is the same "YYYY-MM-DD" the API uses,
    // so the API and the phone agree on what "a day" means.
    #Unique<PuzzleRecord>([\.date])

    var date: String
    var puzzleNumber: Int
    var solution: String
    var updatedAt: Date

    init(_ puzzle: Puzzle) {
        date = puzzle.date
        puzzleNumber = puzzle.puzzleNumber
        solution = puzzle.solution
        updatedAt = puzzle.updatedAt
    }

    /// Copies newer values from the server into this row.
    func update(from puzzle: Puzzle) {
        puzzleNumber = puzzle.puzzleNumber
        solution = puzzle.solution
        updatedAt = puzzle.updatedAt
    }

    /// The plain value the rest of the app uses, so only the storage code knows about SwiftData.
    var puzzle: Puzzle {
        Puzzle(date: date, puzzleNumber: puzzleNumber, solution: solution, updatedAt: updatedAt)
    }
}
