import Foundation
import SwiftData

/// The downloaded word lists. There is only ever one row:
/// LocalStore replaces it instead of adding another.
@Model
final class WordListRecord {
    var words: [String]
    // Added for practice mode. The defaults let SwiftData upgrade a row saved by an
    // older build: it gets no answers and no version, so the next check downloads both.
    var answers: [String] = []
    var version: String = ""
    var downloadedAt: Date

    init(words: [String], answers: [String] = [], version: String = "", downloadedAt: Date = .now) {
        self.words = words
        self.answers = answers
        self.version = version
        self.downloadedAt = downloadedAt
    }
}
