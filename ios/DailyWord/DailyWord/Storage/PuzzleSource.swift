import Foundation

/// Where the puzzles saved on the phone came from. Builds before Lexio's own schedule
/// saved NYT's words, and the repository reads the phone before the server, so those
/// would keep showing the old answers. This clears them once.
enum PuzzleSource {
    static let current = "lexio"
    static let defaultsKey = "puzzleSource"

    /// Safe to call on every launch: after the first successful clear it does nothing.
    /// A fresh install has nothing to clear, so it only records the source.
    static func clearOldPuzzles(in store: LocalStore, defaults: UserDefaults = .standard) {
        guard defaults.string(forKey: defaultsKey) != current else { return }
        // Only marked done if the delete worked, so a failure tries again next launch.
        if (try? store.deleteAllPuzzles()) != nil {
            defaults.set(current, forKey: defaultsKey)
        }
    }
}
