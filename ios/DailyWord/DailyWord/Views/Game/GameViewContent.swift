import SwiftUI

/// The game screen's layout (artboards 01–03). Takes plain values and closures only:
/// it knows nothing about view models, the repository or the database.
struct GameViewContent: View {
    struct Actions {
        var onType: (Character) -> Void = { _ in }
        var onDelete: () -> Void = {}
        var onSubmit: () -> Void = {}
        var onRetry: () -> Void = {}
        var onShowStats: () -> Void = {}
        var onDone: () -> Void = {}
        var onShowRules: () -> Void = {}
        var onDismissResult: () -> Void = {}
        var onPlayAgain: () -> Void = {}
    }

    let screen: GameScreen
    let isResultShown: Bool
    var actions = Actions()

    var body: some View {
        VStack(spacing: 0) {
            header
            switch screen.phase {
            case .loading:
                Spacer()
                ProgressView().tint(Color.textSecondary)
                Spacer()
            case .failed(let reason):
                Spacer()
                ContentUnavailableView {
                    Label("Couldn't load the puzzle", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(reason)
                } actions: {
                    Button("Try again", action: actions.onRetry).buttonStyle(.dwPrimary)
                }
                .foregroundStyle(Color.textPrimary)
                Spacer()
            case .playing, .finished:
                game
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.background)
        .overlay { resultOverlay }
        .animation(.spring(duration: 0.35), value: isResultShown)
        .animation(.easeOut(duration: 0.2), value: screen.message)
    }

    // MARK: Parts

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("LEXIO")
                    .font(.system(size: 24, weight: .heavy))
                    .tracking(3)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                Text(screen.subtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.textSecondary)
            }
            Spacer()
            HStack(spacing: 8) {
                IconButton(systemImage: "info.circle", label: "How to play", action: actions.onShowRules)
                if screen.showsStats {
                    IconButton(systemImage: "chart.bar.fill", label: "Statistics", action: actions.onShowStats)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
    }

    private var game: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                BoardView(rows: screen.board)
                    .padding(.top, 40)
                if let message = screen.message, !isResultShown {
                    Text(message)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.background)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.textPrimary, in: Capsule())
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                        .padding(.top, 2)
                }
            }
            Spacer(minLength: 16)
            KeyboardView(keys: screen.keys, onType: actions.onType, onDelete: actions.onDelete, onSubmit: actions.onSubmit)
                .padding(.bottom, 12)
                .disabled(screen.phase == .finished)
        }
    }

    @ViewBuilder
    private var resultOverlay: some View {
        if isResultShown, let result = screen.result {
            ZStack {
                Color.background.opacity(0.72)
                    .ignoresSafeArea()
                    .onTapGesture(perform: actions.onDismissResult)
                ResultCard(summary: result, onDone: actions.onDone,
                           onShowStats: screen.showsStats ? actions.onShowStats : nil, onDismiss: actions.onDismissResult,
                           onPlayAgain: actions.onPlayAgain)
                    .padding(.horizontal, 24)
            }
            .transition(.opacity.combined(with: .scale(scale: 0.96)))
        }
    }
}

#if DEBUG
#Preview("Empty") { GameViewContent(screen: .previewEmpty, isResultShown: false) }
#Preview("In progress") { GameViewContent(screen: .previewPlaying, isResultShown: false) }
#Preview("Solved") { GameViewContent(screen: .previewWon, isResultShown: true) }
#Preview("Lost") { GameViewContent(screen: .previewLost, isResultShown: true) }
#Preview("Practice") { GameViewContent(screen: .previewPractice, isResultShown: true) }
#Preview("Loading") { GameViewContent(screen: .previewLoading, isResultShown: false) }
#Preview("Failed") { GameViewContent(screen: .previewFailed, isResultShown: false) }
#endif
