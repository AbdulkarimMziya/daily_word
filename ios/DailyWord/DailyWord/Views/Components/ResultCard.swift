import SwiftUI

/// The card shown over the board when a game ends (artboard 03).
struct ResultCard: View {
    let summary: ResultSummary
    /// Leaves the game: Home for today, the archive list for a past day.
    let onDone: () -> Void
    /// Nil on archive days, which have no stats button in their header either.
    let onShowStats: (() -> Void)?
    let onDismiss: () -> Void
    /// Starts another practice word. Only used in practice.
    var onPlayAgain: () -> Void = {}

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 6) {
                ForEach(Array(summary.answer.enumerated()), id: \.offset) { _, letter in
                    TileView(cell: BoardCell(letter: letter, state: summary.won ? .scored(.green) : .scored(.grey)), size: 44)
                }
            }

            VStack(spacing: 4) {
                Label(summary.won ? "Solved in \(summary.guessCount)/6" : "Not this time",
                      systemImage: summary.won ? "party.popper.fill" : "heart.slash.fill")
                    .font(.system(size: 20, weight: .bold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Color.textPrimary, Color.present)
                Text(summary.isPractice
                     ? "Practice · doesn't count toward stats"
                     : "Streak \(summary.streak) \(summary.streak == 1 ? "day" : "days") · Win rate \(summary.winPercent)%")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.textSecondary)
            }

            if summary.isPractice {
                practiceButtons
            } else {
                DistributionBars(counts: summary.distribution, highlight: summary.highlightRow, compact: true)
                    .padding(14)
                    .background(Color.surfaceSunken, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                dailyButtons
            }

            if let next = summary.nextPuzzle {
                Rectangle().fill(Color.divider).frame(height: 1)
                VStack(spacing: 2) {
                    Text("NEXT WORD IN")
                        .font(.system(size: 12, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(Color.textSecondary)
                    Text(timerInterval: Date.now...max(next, .now), countsDown: true)
                        .font(.system(size: 24, weight: .bold).monospacedDigit())
                        .foregroundStyle(Color.textPrimary)
                }
            }
        }
        .padding(24)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(Color.outlineStrong.opacity(0.7), lineWidth: 1) }
        .overlay(alignment: .topTrailing) {
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(Color.surfaceRaised, in: Circle())
            }
            .padding(12)
            .accessibilityLabel("Close")
        }
        .shadow(color: .black.opacity(0.6), radius: 30, y: 24)
    }

    private var dailyButtons: some View {
        HStack(spacing: 10) {
            Button(action: onDone) {
                Text("Done").frame(maxWidth: .infinity)
            }
            .buttonStyle(.dwPrimary)

            if let onShowStats {
                Button(action: onShowStats) {
                    Label("See stats", systemImage: "chart.bar.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.dwSecondary)
            }
        }
    }

    private var practiceButtons: some View {
        HStack(spacing: 10) {
            Button(action: onPlayAgain) {
                Label("Play again", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.dwPrimary)

            Button(action: onDone) {
                Text("Done").frame(maxWidth: .infinity)
            }
            .buttonStyle(.dwSecondary)
        }
    }
}
