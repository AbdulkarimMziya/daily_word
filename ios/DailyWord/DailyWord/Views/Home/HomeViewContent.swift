import SwiftUI

/// Everything Home draws, as plain values.
struct HomeScreen: Equatable {
    enum Phase: Equatable {
        case loading
        case ready
        case failed(String)
    }

    enum Today: Equatable {
        case notPlayed
        case inProgress(guesses: Int)
        case won(guesses: Int)
        case lost(answer: String)
    }

    var phase: Phase
    /// "Wednesday, December 16"
    var dateLabel: String
    var today: Today
    var streak: Int
    var winPercent: Int
    var distribution: [Int]
    var highlightRow: Int?
    /// When tomorrow's word arrives.
    var nextPuzzle: Date

    var isFinished: Bool {
        switch today {
        case .won, .lost: true
        case .notPlayed, .inProgress: false
        }
    }
}

/// Home's layout: changes with today's state. Plain values and closures only.
struct HomeViewContent: View {
    struct Actions {
        var onPlay: () -> Void = {}
        var onRetry: () -> Void = {}
        var onShowRules: () -> Void = {}
        var onShowArchive: () -> Void = {}
        var onPractice: () -> Void = {}
        var onShowStats: () -> Void = {}
    }

    let screen: HomeScreen
    var actions = Actions()

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Spacer(minLength: 12)
            logo
            if screen.isFinished {
                summaryCard.padding(.top, 24)
            } else {
                tagline.padding(.top, 28)
            }
            Spacer(minLength: 12)
            bottomButtons
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.background)
        .animation(.easeOut(duration: 0.2), value: screen)
    }

    // MARK: Parts

    private var topBar: some View {
        HStack(spacing: 8) {
            Spacer()
            IconButton(systemImage: "info.circle", label: "How to play", action: actions.onShowRules)
            IconButton(systemImage: "clock.arrow.circlepath", label: "Archive", action: actions.onShowArchive)
            IconButton(systemImage: "chart.bar.fill", label: "Statistics", action: actions.onShowStats)
        }
        .padding(.top, 12)
    }

    /// LEXIO spelled in game tiles. Smaller once the summary card needs the room.
    private var logo: some View {
        let size: CGFloat = screen.isFinished ? 40 : 52
        return tileRow("LEXIO", [.green, .yellow, .grey, .green, .yellow], size: size)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Lexio")
    }

    private func tileRow(_ word: String, _ tiles: [Tile], size: CGFloat) -> some View {
        HStack(spacing: 6) {
            ForEach(Array(zip(word, tiles).enumerated()), id: \.offset) { _, pair in
                TileView(cell: BoardCell(letter: pair.0, state: .scored(pair.1)), size: size)
            }
        }
    }

    private var tagline: some View {
        VStack(spacing: 6) {
            Text(inProgressGuesses.map { "You're \($0) \($0 == 1 ? "guess" : "guesses") in." } ?? "One word. Six tries. New every day.")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.textPrimary)
            Text(screen.dateLabel)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.textSecondary)
        }
    }

    /// Today's result, streak, distribution and countdown, once today is done.
    private var summaryCard: some View {
        Card(padding: 20) {
            VStack(spacing: 16) {
                switch screen.today {
                case .won(let guesses):
                    Label("Solved in \(guesses)/6", systemImage: "checkmark.seal.fill")
                        .font(.system(size: 20, weight: .bold))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.textPrimary, Color.correct)
                case .lost(let answer):
                    VStack(spacing: 10) {
                        Text("The word was")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.textSecondary)
                        HStack(spacing: 5) {
                            ForEach(Array(answer.enumerated()), id: \.offset) { _, letter in
                                TileView(cell: BoardCell(letter: letter, state: .scored(.grey)), size: 36)
                            }
                        }
                    }
                case .notPlayed, .inProgress:
                    EmptyView()
                }

                Text("Streak \(screen.streak) \(screen.streak == 1 ? "day" : "days") · Win rate \(screen.winPercent)%")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.textSecondary)

                DistributionBars(counts: screen.distribution, highlight: screen.highlightRow, compact: true)
                    .padding(14)
                    .background(Color.surfaceSunken, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                Rectangle().fill(Color.divider).frame(height: 1)

                VStack(spacing: 2) {
                    Text("NEXT WORD IN")
                        .font(.system(size: 12, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(Color.textSecondary)
                    Text(timerInterval: Date.now...max(screen.nextPuzzle, .now), countsDown: true)
                        .font(.system(size: 24, weight: .bold).monospacedDigit())
                        .foregroundStyle(Color.textPrimary)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var bottomButtons: some View {
        VStack(spacing: 12) {
            if screen.isFinished {
                // Today's game is saved on the phone, so this works even if loading failed.
                Button(action: actions.onPlay) {
                    Label("See board", systemImage: "square.grid.3x3.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.dwSecondary)
                practiceButton
            } else {
                if case .failed(let reason) = screen.phase {
                    Text(reason)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.missed)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 4)
                }
                primaryButton
                // How to play is still one tap away in the top bar.
                practiceButton
            }
        }
    }

    /// Unlimited random words that don't count. Works offline once the lists are saved.
    private var practiceButton: some View {
        Button(action: actions.onPractice) {
            Label("Practice", systemImage: "infinity")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.dwSecondary)
        .disabled(screen.phase == .loading)
    }

    @ViewBuilder
    private var primaryButton: some View {
        switch screen.phase {
        case .loading:
            Button(action: {}) {
                HStack(spacing: 10) {
                    ProgressView().tint(Color.onCorrect)
                    Text("Loading words…")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.dwPrimary)
            .disabled(true)
            .opacity(0.7)
        case .failed:
            Button(action: actions.onRetry) {
                Label("Try again", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.dwPrimary)
        case .ready:
            Button(action: actions.onPlay) {
                Label(inProgressGuesses.map { "Continue · \($0)/6" } ?? "Play today's word", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.dwPrimary)
        }
    }

    private var inProgressGuesses: Int? {
        if case .inProgress(let guesses) = screen.today { guesses } else { nil }
    }
}

#if DEBUG
extension HomeScreen {
    static func preview(_ today: Today, phase: Phase = .ready) -> HomeScreen {
        HomeScreen(phase: phase, dateLabel: "Wednesday, December 16", today: today, streak: 9, winPercent: 95,
                   distribution: [1, 3, 9, 14, 7, 2], highlightRow: 3, nextPuzzle: .now.addingTimeInterval(7 * 3600))
    }
}

#Preview("Not played") { HomeViewContent(screen: .preview(.notPlayed)) }
#Preview("In progress") { HomeViewContent(screen: .preview(.inProgress(guesses: 3))) }
#Preview("Won") { HomeViewContent(screen: .preview(.won(guesses: 4))) }
#Preview("Lost") { HomeViewContent(screen: .preview(.lost(answer: "FROST"))) }
#Preview("Loading") { HomeViewContent(screen: .preview(.notPlayed, phase: .loading)) }
#Preview("Failed") { HomeViewContent(screen: .preview(.notPlayed, phase: .failed("You're offline. Connect to the internet and try again."))) }
#endif
