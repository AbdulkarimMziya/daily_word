/// The result for one letter of a guess. Game logic only: it says what happened,
/// and the UI decides how that looks (colours, emoji).
nonisolated enum Tile: Equatable {
    case green    // the right letter in the right spot
    case yellow   // in the answer, but in a different spot
    case grey     // not in the answer, or every copy of it is already used
}
