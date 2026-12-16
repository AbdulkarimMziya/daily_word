/// One submitted guess and how each of its letters scored.
nonisolated struct GuessRow: Equatable {
    let word: String
    let tiles: [Tile]
}
