import Foundation

/// The "YYYY-MM-DD" text that names a day everywhere: in the API's ?date=, as the
/// key of every stored row, and in the repository. Kept in one place so they always agree.
nonisolated enum DayKey {
    static func string(for date: Date, in timeZone: TimeZone) -> String {
        // ISO8601FormatStyle uses UTC unless told otherwise, which would ask for
        // tomorrow's puzzle every evening in Vancouver.
        date.formatted(Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day())
    }
}
