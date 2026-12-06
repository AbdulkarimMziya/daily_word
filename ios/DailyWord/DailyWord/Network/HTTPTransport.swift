import Foundation

/// Anything that can send a request and hand back the raw reply.
/// URLSession is the real one. Tests pass a fake so they never touch the network.
nonisolated protocol HTTPTransport {
    func send(_ request: URLRequest) async throws -> (Data, URLResponse)
}

nonisolated extension URLSession: HTTPTransport {
    func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        try await data(for: request)
    }
}
