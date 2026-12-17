import SwiftUI

/// The rules, opened from the start screen and from the ⓘ button in the game.
/// Fixed text and example tiles, so there's no wrapper: nothing to load.
struct HowToPlayView: View {
    var onClose: () -> Void = {}

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("How to play")
                            .font(.system(size: 32, weight: .heavy))
                            .foregroundStyle(Color.textPrimary)
                        Text("Guess the word in 6 tries.")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.textSecondary)
                    }
                    Spacer()
                    IconButton(systemImage: "xmark", label: "Close", action: onClose)
                }

                VStack(alignment: .leading, spacing: 10) {
                    bullet("Each guess must be a real 5-letter word. Tap Enter to play it.")
                    bullet("After each guess, the tiles change colour to show how close you were.")
                }

                Card {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("Examples")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color.textPrimary)
                        example("frost", highlight: 0, tile: .green, text: "**F** is in the word and in the right spot.")
                        example("crane", highlight: 2, tile: .yellow, text: "**A** is in the word but in a different spot.")
                        example("slate", highlight: 3, tile: .grey, text: "**T** is not in the word at all.")
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    bullet("A letter you guess twice only lights up as many times as it's in the answer.")
                    bullet("The keyboard keeps the best colour for each letter, so you can see what's left.")
                    bullet("A new word arrives every day at midnight.")
                    bullet("Past days are in the Archive. Playing them doesn't change your streak.")
                }
            }
            .padding(24)
        }
        .scrollIndicators(.hidden)
        .background(Color.background)
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Circle().fill(Color.correct).frame(width: 6, height: 6).offset(y: -2)
            Text(text)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// A word with one scored tile; the other letters are shown as typed.
    private func example(_ word: String, highlight: Int, tile: Tile, text: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                ForEach(Array(word.enumerated()), id: \.offset) { index, letter in
                    TileView(cell: BoardCell(letter: letter, state: index == highlight ? .scored(tile) : .typed), size: 40)
                }
            }
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.textSecondary)
        }
    }
}

#if DEBUG
#Preview { HowToPlayView() }
#endif
