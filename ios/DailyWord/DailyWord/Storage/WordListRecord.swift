import Foundation
import SwiftData

/// The downloaded list of allowed guesses. There is only ever one row:
/// LocalStore replaces it instead of adding another.
@Model
final class WordListRecord {
    var words: [String]
    var downloadedAt: Date

    init(words: [String], downloadedAt: Date = .now) {
        self.words = words
        self.downloadedAt = downloadedAt
    }
}
