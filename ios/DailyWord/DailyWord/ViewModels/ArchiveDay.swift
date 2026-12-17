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
    /// Guesses made so far, for "3/6" or "2 guesses in".
    var guessCount = 0

    // The date is already unique, so SwiftUI lists can use it to tell rows apart.
    var id: String { date }
}

/// One month of the archive list.
nonisolated struct ArchiveSection: Equatable, Identifiable {
    let id: String          // "YYYY-MM"
    let title: String       // "DECEMBER 2026"
    var days: [ArchiveDay]
}

/// Which days the archive list shows. Unplayed includes games started but not
/// finished, since those still need playing.
nonisolated enum ArchiveFilter: CaseIterable, Equatable {
    case all
    case unplayed
    case solved

    var title: String {
        switch self {
        case .all: "All"
        case .unplayed: "Unplayed"
        case .solved: "Solved"
        }
    }

    func includes(_ status: ArchiveDay.Status) -> Bool {
        switch self {
        case .all: true
        case .unplayed: status == .notPlayed || status == .inProgress
        case .solved: status == .won
        }
    }
}
