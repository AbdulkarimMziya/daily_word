import Foundation

/// Talks to the Daily Word backend and turns each reply into a Swift value or an APIError.
nonisolated struct APIClient {
    let host: String
    let apiKey: String
    let transport: any HTTPTransport
    /// A new puzzle starts at the player's midnight, not UTC's.
    let timeZone: TimeZone

    init(
        host: String,
        apiKey: String,
        transport: any HTTPTransport = URLSession.shared,
        timeZone: TimeZone = .current
    ) {
        self.host = host
        self.apiKey = apiKey
        self.transport = transport
        self.timeZone = timeZone
    }

    /// The client the app uses, built from the values Secrets.xcconfig puts into Info.plist.
    static func live() -> APIClient {
        let info = Bundle.main.infoDictionary ?? [:]
        let host = info["API_HOST"] as? String ?? ""
        let key = info["API_KEY"] as? String ?? ""
        
        guard !host.isEmpty, !key.isEmpty else {
            fatalError("API_HOST or API_KEY is empty. Copy Config/Secrets.example.xcconfig to DailyWord/Secrets.xcconfig and fill it in.")
        }
        return APIClient(host: host, apiKey: key)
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

    /// Every allowed guess, as a Set because the engine only asks "is this a word?".
    func words() async throws(APIError) -> Set<String> {
        let data = try await get("/api/words/")
        let response: WordsResponse
        do {
            response = try Self.makeDecoder().decode(WordsResponse.self, from: data)
        } catch {
            throw .badData
        }
        // The server sends count so a short or broken list is caught here,
        // before the engine starts rejecting real words.
        guard response.words.count == response.count else { throw .badData }
        return Set(response.words)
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

    /// Sends one GET with the key attached and turns the status code into data or an APIError.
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
        request.setValue(apiKey, forHTTPHeaderField: "X-API-Key")
        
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
