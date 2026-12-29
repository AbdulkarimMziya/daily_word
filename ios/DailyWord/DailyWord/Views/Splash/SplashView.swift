import SwiftUI

/// The first thing the app draws: the Lexio tiles, centred exactly where the launch
/// screen left them, so the hand-off can't be seen. Says what's happening only when
/// loading is slow, which means the server is waking up.
struct SplashView: View {
    /// True while the word list or today's puzzle is still loading.
    let isWaiting: Bool

    @State private var isRevealed = false
    @State private var isSlow = false

    private let letters = Array("LEXIO")
    private let tiles: [Tile] = [.green, .yellow, .grey, .green, .yellow]

    var body: some View {
        ZStack {
            Color.background
            HStack(spacing: 6) {
                ForEach(letters.indices, id: \.self) { i in
                    TileView(cell: BoardCell(letter: isRevealed ? letters[i] : nil,
                                             state: .scored(tiles[i])), size: 52)
                        // One after another, like a row being scored.
                        .animation(.spring(duration: 0.35).delay(Double(i) * 0.06), value: isRevealed)
                }
            }
            if isWaiting && isSlow {
                VStack(spacing: 10) {
                    ProgressView().tint(Color.textSecondary)
                    Text("Waking up the server…\nThe first launch can take up to a minute.")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.textSecondary)
                }
                .offset(y: 110)
                .transition(.opacity)
            }
        }
        // iOS centres the launch image on the whole screen, not the safe area;
        // matching that keeps the tiles from jumping at the hand-off.
        .ignoresSafeArea()
        .task {
            isRevealed = true
            // Only explain if it's actually slow; a fast launch never sees this.
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation { isSlow = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isWaiting && isSlow ? "Lexio. Waking up the server." : "Lexio")
    }
}

#if DEBUG
#Preview("Fast launch") { SplashView(isWaiting: false) }
#Preview("Slow server") { SplashView(isWaiting: true) }
#endif
