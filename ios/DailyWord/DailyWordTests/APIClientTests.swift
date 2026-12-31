import Foundation
import Testing
@testable import DailyWord

/// Stands in for URLSession: gives back a fixed reply and remembers the request it got.
final class FakeTransport: HTTPTransport {
    let status: Int
    let body: String
    let error: (any Error)?
    private(set) var lastRequest: URLRequest?

    init(status: Int = 200, body: String = "", error: (any Error)? = nil) {
        self.status = status
        self.body = body
        self.error = error
    }

    func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        lastRequest = request
        if let error {
            throw error
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        return (Data(body.utf8), response)
    }
}

struct APIClientTests {
    // The exact reply the live API gave for 1 Dec 2026.
    static let puzzleJSON = #"{"date":"2026-12-01","puzzle_number":1991,"solution":"sauce","updated_at":"2026-12-01T17:12:43.129093Z"}"#

    let vancouver = TimeZone(identifier: "America/Vancouver")!

    func client(_ fake: FakeTransport) -> APIClient {
        APIClient(host: "example.test", transport: fake, timeZone: vancouver)
    }

    func vancouverDate(_ day: Int, month: Int = 12, hour: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = vancouver
        return calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    // MARK: Puzzles

    @Test func decodesPuzzle() async throws {
        let fake = FakeTransport(body: Self.puzzleJSON)
        let puzzle = try await client(fake).puzzle(for: vancouverDate(1, hour: 12))
        #expect(puzzle.date == "2026-12-01")
        #expect(puzzle.puzzleNumber == 1991)
        #expect(puzzle.solution == "sauce")
        #expect(abs(puzzle.updatedAt.timeIntervalSince1970 - 1_796_145_163.129) < 0.001)
    }

    @Test func acceptsTimestampWithoutFraction() async throws {
        let json = #"{"date":"2026-12-01","puzzle_number":1991,"solution":"sauce","updated_at":"2026-12-01T17:12:43Z"}"#
        let puzzle = try await client(FakeTransport(body: json)).puzzle(for: vancouverDate(1, hour: 12))
        #expect(puzzle.updatedAt.timeIntervalSince1970 == 1_796_145_163)
    }

    @Test func sendsDateAndAcceptHeaderButNoKey() async throws {
        let fake = FakeTransport(body: Self.puzzleJSON)
        _ = try await client(fake).puzzle(for: vancouverDate(1, hour: 12))
        let request = try #require(fake.lastRequest)
        #expect(request.url?.absoluteString == "https://example.test/api/puzzles/?date=2026-12-01")
        #expect(request.value(forHTTPHeaderField: "X-API-Key") == nil)   // the API is public; no key is sent
        #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
    }

    // 9 pm on 30 Nov in Vancouver is already 1 Dec in UTC. The player still wants the 30th.
    @Test func dayUsesLocalTimeZoneNotUTC() {
        let client = client(FakeTransport())
        #expect(client.dayString(for: vancouverDate(30, month: 11, hour: 21)) == "2026-11-30")
    }

    @Test(arguments: [
        (400, APIError.badDate),
        (403, .forbidden),
        (404, .noPuzzle),
        (429, .tooManyRequests),
        (500, .upstream),
        (502, .upstream),
        (418, .unexpected(418)),
    ])
    func statusCodesBecomeErrors(status: Int, expected: APIError) async {
        let fake = FakeTransport(status: status, body: #"{"detail":"nope"}"#)
        await #expect(throws: expected) {
            try await client(fake).puzzle(for: vancouverDate(1, hour: 12))
        }
    }

    @Test func noReplyMeansOffline() async {
        let fake = FakeTransport(error: URLError(.notConnectedToInternet))
        await #expect(throws: APIError.offline) {
            try await client(fake).puzzle(for: vancouverDate(1, hour: 12))
        }
    }

    @Test func garbledBodyIsBadData() async {
        let fake = FakeTransport(body: "<!DOCTYPE html><html>not json</html>")
        await #expect(throws: APIError.badData) {
            try await client(fake).puzzle(for: vancouverDate(1, hour: 12))
        }
    }

    // MARK: Words

    @Test func decodesBothLists() async throws {
        let fake = FakeTransport(body: #"{"version":"abc123","count":3,"words":["aahed","crane","sauce"],"answers":["crane","sauce"]}"#)
        let lists = try await client(fake).wordLists()
        #expect(lists == WordLists(version: "abc123", words: ["aahed", "crane", "sauce"], answers: ["crane", "sauce"]))
        #expect(fake.lastRequest?.url?.absoluteString == "https://example.test/api/words/")
        #expect(fake.lastRequest?.value(forHTTPHeaderField: "X-API-Key") == nil)
    }

    @Test func countMismatchIsBadData() async {
        let fake = FakeTransport(body: #"{"version":"abc123","count":4,"words":["aahed","crane","sauce"],"answers":["sauce"]}"#)
        await #expect(throws: APIError.badData) {
            try await client(fake).wordLists()
        }
    }

    @Test func noAnswersIsBadData() async {
        let fake = FakeTransport(body: #"{"version":"abc123","count":1,"words":["sauce"],"answers":[]}"#)
        await #expect(throws: APIError.badData) {
            try await client(fake).wordLists()
        }
    }

    @Test func versionCallsTheSmallEndpoint() async throws {
        let fake = FakeTransport(body: #"{"version":"abc123"}"#)
        #expect(try await client(fake).wordsVersion() == "abc123")
        #expect(fake.lastRequest?.url?.absoluteString == "https://example.test/api/words/version/")
    }

    // MARK: Health

    @Test func healthCallsHealthPath() async throws {
        let fake = FakeTransport(body: #"{"status":"ok"}"#)
        try await client(fake).health()
        #expect(fake.lastRequest?.url?.absoluteString == "https://example.test/api/health/")
    }

    @Test func puzzleOnDayUsesTheDayAsGiven() async throws {
        let fake = FakeTransport(body: Self.puzzleJSON)
        _ = try await client(fake).puzzle(on: "2026-12-01")
        #expect(fake.lastRequest?.url?.absoluteString == "https://example.test/api/puzzles/?date=2026-12-01")
    }
}
