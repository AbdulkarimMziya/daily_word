/// The rules of the game: scoring a guess against the answer, and deciding whether
/// a guess may be played. No UI, no network and no saved state, so every rule can be
/// tested on its own.
///
/// `nonisolated` because it never touches the UI: it doesn't need the main actor,
/// so tests and background code can call it directly.
nonisolated struct WordleEngine {
    /// Every word a player is allowed to guess, in lowercase.
    /// Passed in when the engine is created rather than loaded from a file here,
    /// so tests can use a tiny set and the app loads the full list once.
    let words: Set<String>

    /// Scores a guess against the answer and returns one tile per letter, in order:
    /// green for the right spot, yellow for in the word but elsewhere, grey otherwise.
    ///
    /// Two passes, because duplicate letters must be handled in order: greens claim
    /// their letters first, and only the letters left over can be yellow. Otherwise
    /// guessing "eerie" against "perky" would wrongly show three yellow or green Es.
    ///
    /// Case is ignored. Assumes the guess already passed `check`, so both are 5 letters.
    func score(_ guess: String, answer: String) -> [Tile] {
        let g = Array(guess.lowercased())
        let a = Array(answer.lowercased())
        
        var tiles = Array(repeating: Tile.grey, count: 5)
        var left: [Character:Int] = [:]
        
        for i in 0..<5 {
            if g[i] == a[i] {
                tiles[i] = .green
            } else {
                left[a[i], default: 0] += 1     
            }
            
        }
        
        for j in 0..<5 {
            if tiles[j] == .green {
                continue
            }
            
            if left[g[j], default: 0] > 0 {
                tiles[j] = .yellow
                left[g[j], default: 0] -= 1
            }
        }
        
        return tiles
    }
    

    /// Decides whether a guess may be played, and if not, why: too short, or not a
    /// real word. The UI turns the answer into "Not enough letters" or "Not in word list".
    /// Case is ignored: "CRANE" and "crane" are the same guess.
    func check(_ guess: String) -> GuessCheck {
        guard guess.count == 5 else { return .tooShort }
        
        let word = guess.lowercased()
        
        if !words.contains(word) { return .notAWord }
        return .ok
    }
}
