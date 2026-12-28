import Foundation
import Observation

/// Feeds the home screen: gets the word list and today's puzzle onto the phone while
/// the player is looking at it, and says where today's game stands.
@Observable
final class StartViewModel {
    enum Status: Equatable {
        case loading
        case ready
        case failed(APIError)
    }

    /// Where today's daily game stands, which decides what Home offers.
    enum Today: Equatable {
        case notPlayed
        case inProgress(guesses: Int)
        case won(guesses: Int)
        case lost(answer: String)   // uppercase; empty if the puzzle somehow isn't saved

        var isFinished: Bool {
            switch self {
            case .won, .lost: true
            case .notPlayed, .inProgress: false
            }
        }
    }

    private(set) var status: Status = .loading
    private(set) var today: Today = .notPlayed

    private let repository: PuzzleRepository
    private let store: LocalStore
    private let timeZone: TimeZone

    init(repository: PuzzleRepository, store: LocalStore, timeZone: TimeZone = .current, now: Date = .now) {
        self.repository = repository
        self.store = store
        self.timeZone = timeZone
        // Read the phone before the first frame, so Home opens already in the right state
        // instead of drawing "not played" and then animating into today's result.
        refreshToday(now: now)
        if hasEverythingSaved(now: now) {
            status = .ready
        }
    }

    /// Both calls read from the phone first, so after the first launch this is instant
    /// and works offline. Only a launch with nothing saved needs the network.
    func prepare(now: Date = .now) async {
        // Already ready from what's saved: stay ready while checking, so the button doesn't
        // flicker to "Loading…" and back on every launch.
        if status != .ready {
            status = .loading
        }
        // Read first, so a game already saved shows even while (or if) loading fails.
        refreshToday(now: now)
        do throws(APIError) {
            _ = try await repository.words()
            _ = try await repository.puzzle(for: now)
            status = .ready
        } catch {
            status = .failed(error)
        }
        refreshToday(now: now)
    }

    /// Re-reads today's game. Called whenever Home appears, so coming back from the
    /// game, or opening the app on a new day, shows the right state.
    func refreshToday(now: Date = .now) {
        let key = DayKey.string(for: now, in: timeZone)
        // A store that can't be read counts as "not played": the game screen will try again.
        guard let game = try? store.game(on: key) else {
            today = .notPlayed
            return
        }
        // Same rule as the archive: won, then finished, then started.
        if game.isWon {
            today = .won(guesses: game.guesses.count)
        } else if game.isFinished {
            let answer = (try? store.puzzle(on: key))?.solution.uppercased() ?? ""
            today = .lost(answer: answer)
        } else if game.guesses.isEmpty {
            today = .notPlayed
        } else {
            today = .inProgress(guesses: game.guesses.count)
        }
    }

    /// True when today's puzzle and the word list are both on the phone, so Home can
    /// offer Play straight away without waiting for the network.
    private func hasEverythingSaved(now: Date) -> Bool {
        let day = DayKey.string(for: now, in: timeZone)
        let puzzle = try? store.puzzle(on: day)
        let words = try? store.words()
        return puzzle != nil && words != nil
    }
}
