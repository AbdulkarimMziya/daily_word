import SwiftUI

/// The square outlined buttons in headers (archive, stats, close).
struct IconButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.textPrimary)
                .frame(width: 40, height: 40)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.outline, lineWidth: 1) }
        }
        .accessibilityLabel(label)
    }
}

/// A rounded panel: surface fill with a hairline outline.
struct Card<Content: View>: View {
    var padding: CGFloat = 18
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.outline, lineWidth: 1) }
    }
}

/// A small coloured result tag, like "3/6" or "X/6".
struct StatusChip: View {
    let text: String
    let systemImage: String
    let color: Color

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.system(size: 13, weight: .bold))
            .labelStyle(TightLabelStyle())
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(color.opacity(Color.chipOpacity), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

/// A small pill that looks like a button inside a tappable row (Play, Resume).
struct PillLabel: View {
    enum Kind { case neutral, outline }

    let text: String
    let systemImage: String
    let kind: Kind

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        Label(text, systemImage: systemImage)
            .font(.system(size: 13, weight: .bold))
            .labelStyle(TightLabelStyle())
            .foregroundStyle(kind == .neutral ? Color.background : Color.present)
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(kind == .neutral ? Color.textPrimary : .clear, in: shape)
            .overlay { if kind == .outline { shape.strokeBorder(Color.present, lineWidth: 1) } }
    }
}

/// Icon and text closer together than the system Label.
struct TightLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}

/// Guess-distribution bars. Compact in the result card, large on the stats sheet.
struct DistributionBars: View {
    let counts: [Int]
    let highlight: Int?
    var compact = false

    var body: some View {
        let most = max(counts.max() ?? 0, 1)
        VStack(alignment: .leading, spacing: compact ? 6 : 10) {
            ForEach(counts.indices, id: \.self) { i in
                let on = i == highlight
                HStack(spacing: 10) {
                    Text("\(i + 1)")
                        .font(.system(size: compact ? 12 : 13, weight: .bold))
                        .foregroundStyle(on ? Color.correct : Color.textSecondary)
                        .frame(width: 10)
                    GeometryReader { geo in
                        let minWidth: CGFloat = compact ? 24 : 28
                        let width = max(minWidth, geo.size.width * CGFloat(counts[i]) / CGFloat(most) - (compact ? 28 : 0))
                        HStack(spacing: 8) {
                            bar(count: counts[i], on: on, width: width)
                            if compact {
                                Text("\(counts[i])")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(on ? Color.correct : Color.textSecondary)
                            }
                        }
                    }
                    .frame(height: compact ? 14 : 26)
                }
            }
        }
    }

    @ViewBuilder
    private func bar(count: Int, on: Bool, width: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: compact ? 7 : 8, style: .continuous)
        if compact {
            shape.fill(on ? Color.correct : Color.absent)
                .frame(width: width, height: 14)
                .glow(on ? Color.correctGlow : nil, radius: 12)
        } else {
            Text("\(count)")
                .font(.system(size: 12, weight: on ? .heavy : .bold))
                .foregroundStyle(on ? Color.onCorrect : Color.onAbsent)
                .padding(.trailing, 9)
                .frame(width: width, height: 26, alignment: .trailing)
                .background(on ? Color.correct : Color.surfaceHighlight, in: shape)
                .glow(on ? Color.correctGlow : nil, radius: 14)
        }
    }
}
