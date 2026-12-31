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
    let version: String
    let count: Int
    let words: [String]
    let answers: [String]
}

/// The body of GET /api/words/version/.
nonisolated struct WordsVersionResponse: Codable, Sendable {
    let version: String
}

/// Both word lists, checked and ready to use.
nonisolated struct WordLists: Equatable, Sendable {
    /// Changes whenever either list changes, so the app knows when to download again.
    let version: String
    /// Every allowed guess. A Set because the engine only asks "is this a word?".
    let words: Set<String>
    /// The words a puzzle can be. Practice mode picks from these.
    let answers: [String]
}
