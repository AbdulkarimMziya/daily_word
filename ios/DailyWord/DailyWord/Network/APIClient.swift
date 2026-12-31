import Foundation

/// Talks to the Lexio backend and turns each reply into a Swift value or an APIError.
nonisolated struct APIClient {
    let host: String
    let transport: any HTTPTransport
    /// A new puzzle starts at the player's midnight, not UTC's.
    let timeZone: TimeZone

    init(
        host: String,
        transport: any HTTPTransport = URLSession.shared,
        timeZone: TimeZone = .current
    ) {
        self.host = host
        self.transport = transport
        self.timeZone = timeZone
    }

    /// The client the app uses, pointed at the host AppConfig.xcconfig puts into Info.plist.
    static func live() -> APIClient {
        let host = Bundle.main.infoDictionary?["API_HOST"] as? String ?? ""
        // Empty means the build isn't using AppConfig.xcconfig. Stopping here is clearer
        // than every request failing later with a confusing URL error.
        guard !host.isEmpty else {
            fatalError("API_HOST is empty. Check that both build configurations use DailyWord/AppConfig.xcconfig.")
        }
        return APIClient(host: host)
    }

    /// The puzzle for the day `date` falls on in this client's time zone.
    func puzzle(for date: Date) async throws(APIError) -> Puzzle {
        try await puzzle(on: dayString(for: date))
    }

    /// The puzzle for a "YYYY-MM-DD" day. The repository uses this so that it alone
    /// decides which day it is, and the phone and server can't disagree.
    func puzzle(on day: String) async throws(APIError) -> Puzzle {
        let data = try await get("/api/puzzles/", query: [URLQueryItem(name: "date", value: day)])
        do {
            return try Self.makeDecoder().decode(Puzzle.self, from: data)
        } catch {
            throw .badData
        }
    }

    /// Both word lists: every allowed guess, and the answers practice mode picks from.
    func wordLists() async throws(APIError) -> WordLists {
        let data = try await get("/api/words/")
        let response: WordsResponse
        do {
            response = try Self.makeDecoder().decode(WordsResponse.self, from: data)
        } catch {
            throw .badData
        }
        // The server sends count so a short or broken list is caught here,
        // before the engine starts rejecting real words. No answers means
        // practice would have nothing to pick, so that's broken too.
        guard response.words.count == response.count, !response.answers.isEmpty else { throw .badData }
        return WordLists(version: response.version, words: Set(response.words), answers: response.answers)
    }

    /// Just the lists' version: a few bytes, so the app can check for new lists
    /// on every launch without downloading thousands of words.
    func wordsVersion() async throws(APIError) -> String {
        let data = try await get("/api/words/version/")
        do {
            return try Self.makeDecoder().decode(WordsVersionResponse.self, from: data).version
        } catch {
            throw .badData
        }
    }

    /// "YYYY-MM-DD" for the day `date` falls on in this client's time zone.
    func dayString(for date: Date) -> String {
        DayKey.string(for: date, in: timeZone)
    }

    /// Asks whether the server is up. A sleeping Render service wakes on any request,
    /// so this is the cheapest way to warm it before a real one.
    func health() async throws(APIError) {
        _ = try await get("/api/health/")
    }

    /// Sends one GET and turns the status code into data or an APIError.
    private func get(_ path: String, query: [URLQueryItem] = []) async throws(APIError) -> Data {
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = path
        if !query.isEmpty {
            components.queryItems = query
        }
        guard let url = components.url else {
            fatalError("Can't build a URL from API_HOST \"\(host)\". It should be a bare host name.")
        }

        var request = URLRequest(url: url)
        // DRF answers with an HTML page when a client hints it wants one; say JSON outright.
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let reply: (Data, URLResponse)
        do {
            reply = try await transport.send(request)
        } catch {
            throw .offline
        }
        let (data, response) = reply

        guard let http = response as? HTTPURLResponse else { throw .badData }
        switch http.statusCode {
        case 200:
            return data
        case 400:
            throw .badDate
        case 403:
            throw .forbidden
        case 404:
            // The day is allowed but nothing is scheduled for it: the server's schedule
            // ran out. Its own case, so the player isn't told the day doesn't exist.
            throw .noPuzzle
        case 429:
            throw .tooManyRequests
        case 500...599:
            throw .upstream
        default:
            throw .unexpected(http.statusCode)
        }
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        // Django sends microseconds (".129093Z"), which the plain .iso8601 strategy
        // rejects. It also leaves the fraction out when it's zero, so accept both.
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text) {
                return date
            }
            if let date = try? Date.ISO8601FormatStyle().parse(text) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not an ISO 8601 date: \(text)")
        }
        return decoder
    }
}
