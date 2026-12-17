import Foundation
import Testing
@testable import DailyWord

struct StatsTests {
    func won(_ date: String, in guesses: Int = 4) -> FinishedGame {
        FinishedGame(date: date, isWon: true, guessCount: guesses)
    }

    func lost(_ date: String) -> FinishedGame {
        FinishedGame(date: date, isWon: false, guessCount: 6)
    }

    @Test func noGamesIsAllZero() {
        let stats = Stats(games: [], today: "2026-12-15")
        #expect(stats == Stats())
        #expect(stats.winPercent == 0)
    }

    @Test func countsPlayedWinsAndPercent() {
        let stats = Stats(games: [won("2026-12-10"), lost("2026-12-11"), won("2026-12-12")], today: "2026-12-12")
        #expect(stats.played == 3)
        #expect(stats.wins == 2)
        #expect(stats.winPercent == 67)
    }

    @Test func distributionCountsWinsByGuesses() {
        let stats = Stats(games: [won("2026-12-10", in: 3), won("2026-12-11", in: 3), won("2026-12-12", in: 6)], today: "2026-12-12")
        #expect(stats.distribution == [0, 0, 2, 0, 0, 1])
    }

    @Test func consecutiveWinsMakeAStreak() {
        let stats = Stats(games: [won("2026-12-10"), won("2026-12-11"), won("2026-12-12")], today: "2026-12-12")
        #expect(stats.currentStreak == 3)
        #expect(stats.maxStreak == 3)
    }

    @Test func aLossResetsTheStreak() {
        let stats = Stats(games: [won("2026-12-10"), lost("2026-12-11"), won("2026-12-12")], today: "2026-12-12")
        #expect(stats.currentStreak == 1)
        #expect(stats.maxStreak == 1)
    }

    @Test func aMissedDayBreaksTheStreak() {
        let stats = Stats(games: [won("2026-12-10"), won("2026-12-11"), won("2026-12-13")], today: "2026-12-13")
        #expect(stats.currentStreak == 1)
        #expect(stats.maxStreak == 2)
    }

    // Not having played yet today doesn't break the streak; missing all of yesterday does.
    @Test func streakLastsUntilADayIsMissed() {
        let games = [won("2026-12-10"), won("2026-12-11")]
        #expect(Stats(games: games, today: "2026-12-12").currentStreak == 2)
        #expect(Stats(games: games, today: "2026-12-13").currentStreak == 0)
    }

    @Test func streaksCrossMonthEnds() {
        let stats = Stats(games: [won("2026-11-30"), won("2026-12-01")], today: "2026-12-01")
        #expect(stats.currentStreak == 2)
    }

    // MARK: Archive games

    @Test func archiveGamesCountAsPlayedButNotForStreaks() {
        let archived = FinishedGame(date: "2026-12-11", isWon: true, guessCount: 3, countsTowardStreak: false)
        let stats = Stats(games: [won("2026-12-10"), archived, won("2026-12-12")], today: "2026-12-12")
        #expect(stats.played == 3)
        #expect(stats.wins == 3)
        // The archive win doesn't fill the gap on the 11th.
        #expect(stats.currentStreak == 1)
    }

    @Test func archiveLossDoesntBreakAStreak() {
        let archived = FinishedGame(date: "2026-11-01", isWon: false, guessCount: 6, countsTowardStreak: false)
        let stats = Stats(games: [archived, won("2026-12-10"), won("2026-12-11")], today: "2026-12-11")
        #expect(stats.currentStreak == 2)
        #expect(stats.winPercent == 67)
    }

    @Test func dayNumbersAreOneApart() {
        #expect(DayKey.number(for: "2026-12-31")! + 1 == DayKey.number(for: "2027-01-01"))
        #expect(DayKey.number(for: "not a day") == nil)
        #expect(DayKey.key(forNumber: DayKey.number(for: "2024-02-29")!) == "2024-02-29")
    }
}

@MainActor
struct StatsViewModelTests {
    @Test func refreshCountsOnlyFinishedGames() throws {
        let store = LocalStore(container: try LocalStore.makeContainer(inMemory: true))
        try store.save(GameRecord(date: "2026-12-14", guesses: ["crane", "sauce"], isFinished: true, isWon: true))
        try store.save(GameRecord(date: "2026-12-15", guesses: ["crane"]))

        let vancouver = TimeZone(identifier: "America/Vancouver")!
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = vancouver
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 12))!

        let model = StatsViewModel(store: store, timeZone: vancouver)
        model.refresh(now: now)
        #expect(model.stats.played == 1)
        #expect(model.stats.distribution[1] == 1)
        #expect(model.stats.currentStreak == 1)
    }
}

// MARK: This week

extension StatsViewModelTests {
    @Test func weekRunsMondayToSundayWithEachDayMarked() throws {
        let store = LocalStore(container: try LocalStore.makeContainer(inMemory: true))
        try store.save(GameRecord(date: "2026-12-14", guesses: ["crane"], isFinished: true, isWon: true))
        // An archive win on the 15th doesn't fill in a missed daily game.
        try store.save(GameRecord(date: "2026-12-15", guesses: ["crane"], isFinished: true, isWon: true, countsTowardStreak: false))

        let vancouver = TimeZone(identifier: "America/Vancouver")!
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = vancouver
        let wednesday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 12))!

        let model = StatsViewModel(store: store, timeZone: vancouver)
        model.refresh(now: wednesday)

        #expect(model.week.map(\.date) == ["2026-12-14", "2026-12-15", "2026-12-16", "2026-12-17", "2026-12-18", "2026-12-19", "2026-12-20"])
        #expect(model.week.map(\.letter) == ["M", "T", "W", "T", "F", "S", "S"])
        #expect(model.week.map(\.state) == [.won, .missed, .today, .future, .future, .future, .future])
    }
}
