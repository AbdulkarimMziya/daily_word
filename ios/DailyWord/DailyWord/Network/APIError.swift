/// Everything that can go wrong when talking to the backend, in terms the app can act on.
nonisolated enum APIError: Error, Equatable {
    case badDate          // 400: the date is malformed, before launch, or too far ahead
    case forbidden        // 403: refused. The API is public now, so this shouldn't happen
    case noPuzzle         // 404: no puzzle is scheduled for this day yet
    case tooManyRequests  // 429: throttled, so wait a minute before trying again
    case upstream         // 5xx: the server failed, so a retry later may work
    case offline          // no reply at all: no internet, or the server couldn't be reached
    case badData          // a 200 whose body can't be trusted
    case unexpected(Int)  // any other status, kept so it can be shown or logged
}

extension APIError {
    /// What to tell the player, in plain words, when loading fails.
    var userMessage: String {
        switch self {
        case .offline: "You're offline. Connect to the internet and try again."
        case .tooManyRequests: "Too many requests. Wait a minute and try again."
        case .upstream: "The server is having trouble. Try again in a moment."
        case .badDate: "This day doesn't have a puzzle."
        case .noPuzzle: "This day's puzzle isn't ready yet. Try again later."
        case .forbidden, .badData, .unexpected: "Something went wrong on our side. Try again later."
        }
    }
}
