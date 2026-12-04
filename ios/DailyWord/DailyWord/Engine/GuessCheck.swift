/// Whether a guess may be played, and if not, why. An enum instead of a plain
/// true/false, so the UI can show the right message for each reason.
nonisolated enum GuessCheck: Equatable {
    case ok         // 5 letters and a real word: score it
    case tooShort   // fewer than 5 letters: "Not enough letters"
    case notAWord   // 5 letters, but not in the word list: "Not in word list"
}
