import Foundation
import Testing
@testable import DailyWord

@MainActor
struct ArchiveTests {
    let vancouver = TimeZone(identifier: "America/Vancouver")!
    let store: LocalStore
    let archive: ArchiveViewModel

    init() throws {
        let store = LocalStore(container: try LocalStore.makeContainer(inMemory: true))
        self.store = store
        // Starts on 20 Nov so the December dates below have a month before them.
        archive = ArchiveViewModel(store: store, timeZone: TimeZone(identifier: "America/Vancouver")!, firstDay: "2026-11-20")
    }

    func vancouverDate(_ day: Int, hour: Int, minute: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = vancouver
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    // MARK: The list

    @Test func runsFromTodayBackToTheFirstDay() {
        archive.refresh(now: vancouverDate(16, hour: 12))
        #expect(archive.days.first?.date == "2026-12-16")
        #expect(archive.days.last == ArchiveDay(date: "2026-11-20", puzzleNumber: 1, status: .notPlayed))
    }

    // Same sum as the server: days since the first day + 1.
    @Test func puzzleNumbersCountFromOne() {
        archive.refresh(now: vancouverDate(16, hour: 12))
        #expect(archive.days.first { $0.date == "2026-12-01" }?.puzzleNumber == 12)
        #expect(archive.days.first?.puzzleNumber == 27)
    }

    @Test func theRealArchiveStartsOnLaunchDay() {
        let real = ArchiveViewModel(store: store, timeZone: vancouver)
        real.refresh(now: vancouverDate(31, hour: 12))
        #expect(real.days.map(\.date) == ["2026-12-31", "2026-12-30", "2026-12-29"])
        #expect(real.days.last?.puzzleNumber == 1)
    }

    @Test func beforeLaunchTheListIsEmpty() {
        let real = ArchiveViewModel(store: store, timeZone: vancouver)
        real.refresh(now: vancouverDate(28, hour: 12))
        #expect(real.days.isEmpty)
    }

    // 11:30 pm on the 16th in Vancouver is already the 17th in UTC. The list must not show the 17th.
    @Test func endsOnTodayInLocalTime() {
        archive.refresh(now: vancouverDate(16, hour: 23, minute: 30))
        #expect(archive.days.first?.date == "2026-12-16")
    }

    @Test func daysAreMarkedFromSavedGames() throws {
        try store.save(GameRecord(date: "2026-12-13", guesses: ["crane"], isFinished: true, isWon: false))
        try store.save(GameRecord(date: "2026-12-14", guesses: ["sauce"], isFinished: true, isWon: true))
        try store.save(GameRecord(date: "2026-12-15", guesses: ["crane"]))
        archive.refresh(now: vancouverDate(16, hour: 12))

        let status = Dictionary(uniqueKeysWithValues: archive.days.prefix(5).map { ($0.date, $0.status) })
        #expect(status["2026-12-16"] == .notPlayed)
        #expect(status["2026-12-15"] == .inProgress)
        #expect(status["2026-12-14"] == .won)
        #expect(status["2026-12-13"] == .lost)
        #expect(status["2026-12-12"] == .notPlayed)
    }

    @Test func openingADayGivesAMomentOnThatLocalDay() throws {
        let day = ArchiveDay(date: "2026-03-08", puzzleNumber: 0, status: .notPlayed)   // a daylight-saving day
        let date = try #require(archive.date(for: day))
        #expect(DayKey.string(for: date, in: vancouver) == "2026-03-08")
    }

    // MARK: Playing an archive day

    func gameModel() -> GameViewModel {
        let api = FakeAPI()
        api.wordList = ["crane", "sauce"]
        let repository = PuzzleRepository(api: api, store: store, timeZone: vancouver)
        return GameViewModel(repository: repository, store: store, timeZone: vancouver)
    }

    @Test func archiveGamesDontCountTowardTheStreak() async throws {
        let game = gameModel()
        await game.load(for: vancouverDate(10, hour: 12), now: vancouverDate(16, hour: 12))
        for letter in "crane" { game.type(letter) }
        game.submit()
        #expect(try store.game(on: "2026-12-10")?.countsTowardStreak == false)
    }

    @Test func todaysGameCountsTowardTheStreak() async throws {
        let game = gameModel()
        await game.load(for: vancouverDate(16, hour: 12), now: vancouverDate(16, hour: 12))
        for letter in "crane" { game.type(letter) }
        game.submit()
        #expect(try store.game(on: "2026-12-16")?.countsTowardStreak == true)
    }
}

// MARK: Sections and filters

extension ArchiveTests {
    @Test func sectionsGroupByMonthNewestFirst() {
        archive.refresh(now: vancouverDate(16, hour: 12))
        let sections = archive.sections(.all)
        #expect(sections.first?.title == "DECEMBER 2026")
        #expect(sections.first?.days.count == 16)
        #expect(sections.dropFirst().first?.title == "NOVEMBER 2026")
        #expect(sections.last?.title == "NOVEMBER 2026")
        #expect(sections.count == 2)
    }

    @Test func filtersPickTheRightDays() throws {
        try store.save(GameRecord(date: "2026-12-13", guesses: ["crane"], isFinished: true, isWon: false))
        try store.save(GameRecord(date: "2026-12-14", guesses: ["sauce"], isFinished: true, isWon: true))
        try store.save(GameRecord(date: "2026-12-15", guesses: ["crane"]))
        archive.refresh(now: vancouverDate(16, hour: 12))

        let solved = archive.sections(.solved).flatMap(\.days).map(\.date)
        #expect(solved == ["2026-12-14"])

        let unplayed = archive.sections(.unplayed).flatMap(\.days).map(\.date)
        #expect(unplayed.contains("2026-12-15"))   // started but not finished
        #expect(!unplayed.contains("2026-12-14"))
        #expect(!unplayed.contains("2026-12-13"))
    }
}
