import Foundation

/// One day's puzzle as the backend sends it. The decoder maps the API's
/// snake_case keys (puzzle_number) to these camelCase names.
nonisolated struct Puzzle: Codable, Equatable, Sendable {
    let date: String        // "YYYY-MM-DD", kept as text because it's also the cache key
    let puzzleNumber: Int
    let solution: String
    let updatedAt: Date
}

/// The body of GET /api/words/.
nonisolated struct WordsResponse: Codable, Sendable {
    let count: Int
    let words: [String]
}
