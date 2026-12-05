import Testing
@testable import DailyWord

struct WordleEngineTests {
    let engine = WordleEngine(words: ["crane", "plant", "sauce"])

    // The same tricky cases as the backend: duplicate letters are where scoring goes wrong.
    @Test(arguments: [
        ("crane", "crane", [Tile.green, .green, .green, .green, .green]),
        ("crane", "nacre", [.yellow, .yellow, .yellow, .yellow, .green]),
        ("abbey", "babes", [.yellow, .yellow, .green, .green, .grey]),
        // One E in the answer, already used by the green, so the other two Es are grey.
        ("perky", "eerie", [.grey, .green, .green, .grey, .grey]),
        // Two As in the guess but only one A in the answer, so the second A is grey.
        ("apple", "papal", [.yellow, .yellow, .green, .grey, .yellow]),
        ("plant", "crane", [.grey, .grey, .green, .green, .grey]),
    ])
    func scoring(answer: String, guess: String, expected: [Tile]) {
        #expect(engine.score(guess, answer: answer) == expected)
    }

    @Test func scoringIgnoresCase() {
        #expect(engine.score("CRANE", answer: "crane") == Array(repeating: .green, count: 5))
    }

    @Test(arguments: [
        ("crane", GuessCheck.ok),
        ("CRANE", .ok),
        ("cran", .tooShort),
        ("", .tooShort),
        ("zzzzz", .notAWord),
    ])
    func checking(guess: String, expected: GuessCheck) {
        #expect(engine.check(guess) == expected)
    }
}
