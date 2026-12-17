import SwiftUI

/// What the stats sheet draws, as plain values.
struct StatsScreen: Equatable {
    var played: Int
    var winPercent: Int
    var currentStreak: Int
    var maxStreak: Int
    var distribution: [Int]
    var highlightRow: Int?
    var week: [WeekDay]
}

/// The stats sheet's layout (artboard 04). Plain values and closures only.
struct StatsViewContent: View {
    let screen: StatsScreen
    var onClose: () -> Void = {}

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Your stats")
                            .font(.system(size: 32, weight: .heavy))
                            .foregroundStyle(Color.textPrimary)
                        Text("Daily puzzles only. Archive games don't count.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.textSecondary)
                    }
                    Spacer()
                    IconButton(systemImage: "xmark", label: "Close", action: onClose)
                }
                .padding(.bottom, 6)

                numbers
                thisWeek
                distribution
            }
            .padding(24)
        }
        .scrollIndicators(.hidden)
        .background(Color.background)
    }

    private var numbers: some View {
        Card(padding: 0) {
            HStack(spacing: 0) {
                number(screen.played, "Played")
                number(screen.winPercent, "Win %")
                number(screen.currentStreak, "Streak", highlight: screen.currentStreak > 0)
                number(screen.maxStreak, "Best")
            }
            .padding(.vertical, 18)
        }
    }

    private func number(_ value: Int, _ label: String, highlight: Bool = false) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.system(size: 30, weight: .heavy))
                .foregroundStyle(highlight ? Color.correct : Color.textPrimary)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var thisWeek: some View {
        Card(padding: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("This week")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.textPrimary)
                    Spacer()
                    if screen.currentStreak > 0 {
                        Label("\(screen.currentStreak)-day streak", systemImage: "flame.fill")
                            .labelStyle(TightLabelStyle())
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.present)
                    }
                }
                HStack {
                    ForEach(screen.week) { day in
                        VStack(spacing: 6) {
                            WeekDayMark(state: day.state)
                            Text(day.letter)
                                .font(.system(size: 11, weight: day.state == .today ? .bold : .semibold))
                                .foregroundStyle(day.state == .future ? Color.textDisabled : day.state == .today ? Color.textPrimary : Color.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
        }
    }

    private var distribution: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Guess distribution")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textPrimary)
                DistributionBars(counts: screen.distribution, highlight: screen.highlightRow)
            }
        }
    }
}

/// One square of the "This week" row.
private struct WeekDayMark: View {
    let state: WeekDay.State

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        ZStack {
            switch state {
            case .won:
                shape.fill(Color.correct).glow(Color.correctGlow, radius: 10)
                Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.onCorrect)
            case .lost:
                shape.fill(Color.missed.opacity(Color.chipOpacity))
                Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.missed)
            case .missed:
                shape.fill(Color.surfaceHighlight)
            case .today:
                shape.fill(Color.surface)
                shape.strokeBorder(Color.textPrimary, lineWidth: 2)
            case .future:
                shape.strokeBorder(Color.outlineStrong, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            }
        }
        .frame(width: 34, height: 34)
    }
}

#if DEBUG
#Preview("Stats") { StatsViewContent(screen: .preview) }
#Preview("No games yet") { StatsViewContent(screen: .previewEmpty) }
#endif
