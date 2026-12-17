import SwiftUI

/// The archive list's layout (artboard 05). Plain values and closures only.
struct ArchiveViewContent: View {
    let sections: [ArchiveSection]
    let filter: ArchiveFilter
    var onSelectFilter: (ArchiveFilter) -> Void = { _ in }
    var onOpen: (ArchiveDay) -> Void = { _ in }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                Text("Play any past day. It won't affect your streak.")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.textSecondary)

                filterBar

                if sections.isEmpty {
                    Text(filter == .solved ? "No solved days yet." : "Nothing here.")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.textTertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                }

                ForEach(sections) { section in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(section.title)
                            .font(.system(size: 12, weight: .bold))
                            .tracking(1.5)
                            .foregroundStyle(Color.textTertiary)
                            .padding(.leading, 4)
                        Card(padding: 0) {
                            VStack(spacing: 0) {
                                ForEach(section.days) { day in
                                    row(day)
                                    if day.id != section.days.last?.id {
                                        Rectangle().fill(Color.divider).frame(height: 1)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(Color.background)
    }

    private var filterBar: some View {
        HStack(spacing: 3) {
            ForEach(ArchiveFilter.allCases, id: \.self) { option in
                let selected = option == filter
                Button { onSelectFilter(option) } label: {
                    Text(option.title)
                        .font(.system(size: 13, weight: selected ? .bold : .semibold))
                        .foregroundStyle(selected ? Color.textPrimary : Color.textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(selected ? Color.surfaceHighlight : .clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.outline, lineWidth: 1) }
        .animation(.easeOut(duration: 0.15), value: filter)
    }

    private func row(_ day: ArchiveDay) -> some View {
        Button { onOpen(day) } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("#\(day.puzzleNumber)")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.textPrimary)
                    Text(subtitle(day))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.textSecondary)
                }
                Spacer()
                trailing(day)
            }
            .padding(.horizontal, 16)
            .frame(height: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func trailing(_ day: ArchiveDay) -> some View {
        switch day.status {
        case .won:
            HStack(spacing: 10) {
                StatusChip(text: "\(day.guessCount)/6", systemImage: "checkmark.circle.fill", color: .correct)
                chevron
            }
        case .lost:
            HStack(spacing: 10) {
                StatusChip(text: "X/6", systemImage: "xmark.circle.fill", color: .missed)
                chevron
            }
        case .inProgress:
            PillLabel(text: "Resume", systemImage: "arrow.clockwise", kind: .outline)
        case .notPlayed:
            PillLabel(text: "Play", systemImage: "play.fill", kind: .neutral)
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.textDisabled)
    }

    private func subtitle(_ day: ArchiveDay) -> String {
        let date = Self.label(for: day.date)
        guard day.status == .inProgress else { return date }
        return "\(date) · \(day.guessCount) \(day.guessCount == 1 ? "guess" : "guesses") in"
    }

    /// "2026-12-15" → "Tue, Dec 15". Formatting only, so it lives with the layout.
    private static func label(for key: String) -> String {
        guard let date = DayKey.date(for: key, in: .current) else { return key }
        return date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }
}

#if DEBUG
#Preview("Archive") {
    NavigationStack {
        ArchiveViewContent(sections: ArchiveSection.preview, filter: .all)
            .navigationTitle("Archive")
    }
    .preferredColorScheme(.dark)
}
#endif
