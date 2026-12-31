import Foundation

/// What the repository needs from the network. APIClient already does all of it;
/// tests pass a fake so they can count calls and fail on purpose.
nonisolated protocol PuzzleAPI {
    func puzzle(on day: String) async throws(APIError) -> Puzzle
    func wordLists() async throws(APIError) -> WordLists
    func wordsVersion() async throws(APIError) -> String
    func health() async throws(APIError)
}

nonisolated extension APIClient: PuzzleAPI {}
