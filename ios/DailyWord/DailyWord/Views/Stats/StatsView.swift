import SwiftUI

/// The stats sheet's wrapper: owns StatsViewModel, refreshes it when the sheet opens,
/// and hands plain numbers to StatsViewContent.
struct StatsView: View {
    @State private var model: StatsViewModel
    @Environment(\.dismiss) private var dismiss

    init(store: LocalStore) {
        _model = State(initialValue: StatsViewModel(store: store))
    }

    var body: some View {
        StatsViewContent(screen: screen, onClose: { dismiss() })
            .onAppear { model.refresh() }
    }

    private var screen: StatsScreen {
        let stats = model.stats
        // Highlight the row most games were won in, as the design does.
        let most = stats.distribution.max() ?? 0
        return StatsScreen(
            played: stats.played,
            winPercent: stats.winPercent,
            currentStreak: stats.currentStreak,
            maxStreak: stats.maxStreak,
            distribution: stats.distribution,
            highlightRow: most > 0 ? stats.distribution.firstIndex(of: most) : nil,
            week: model.week
        )
    }
}
