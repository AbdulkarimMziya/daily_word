import Foundation

/// The "YYYY-MM-DD" text that names a day everywhere: in the API's ?date=, as the
/// key of every stored row, and in the repository. Kept in one place so they always agree.
nonisolated enum DayKey {
    static func string(for date: Date, in timeZone: TimeZone) -> String {
        // ISO8601FormatStyle uses UTC unless told otherwise, which would ask for
        // tomorrow's puzzle every evening in Vancouver.
        date.formatted(Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day())
    }

    /// Days since 1 Jan 1970 for a "YYYY-MM-DD" key, so "the next day" is just +1,
    /// even across months and years. Nil if the text isn't a real date.
    static func number(for key: String) -> Int? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        guard let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else {
            return nil
        }
        return Int(date.timeIntervalSince1970 / 86_400)
    }
}
