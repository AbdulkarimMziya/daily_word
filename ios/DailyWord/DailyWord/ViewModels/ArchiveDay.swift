/// One row of the archive list: a past day and what happened on it.
nonisolated struct ArchiveDay: Equatable, Identifiable {
    enum Status: Equatable {
        case notPlayed
        case inProgress
        case won
        case lost
    }

    let date: String        // "YYYY-MM-DD"
    let puzzleNumber: Int
    let status: Status

    // The date is already unique, so SwiftUI lists can use it to tell rows apart.
    var id: String { date }
}
