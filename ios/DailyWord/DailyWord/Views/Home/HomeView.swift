import SwiftUI

/// Home's wrapper: shows the StartViewModel RootView shares with the splash (loading +
/// today's state), owns StatsViewModel (streak and distribution), keeps both current,
/// and opens the rules sheet.
struct HomeView: View {
    let onPlay: () -> Void
    let onShowArchive: () -> Void
    let onPractice: () -> Void
    let onShowStats: () -> Void

    /// Owned by RootView, which also uses it to decide when the splash goes away.
    let model: StartViewModel
    @State private var stats: StatsViewModel
    @State private var isRulesShown = false
    @Environment(\.scenePhase) private var scenePhase

    init(model: StartViewModel, store: LocalStore,
         onPlay: @escaping () -> Void, onShowArchive: @escaping () -> Void,
         onPractice: @escaping () -> Void, onShowStats: @escaping () -> Void) {
        self.model = model
        self.onPlay = onPlay
        self.onShowArchive = onShowArchive
        self.onPractice = onPractice
        self.onShowStats = onShowStats
        _stats = State(initialValue: StatsViewModel(store: store))
    }

    var body: some View {
        HomeViewContent(
            screen: screen,
            actions: .init(
                onPlay: onPlay,
                onRetry: { Task { await model.prepare() } },
                onShowRules: { isRulesShown = true },
                onShowArchive: onShowArchive,
                onPractice: onPractice,
                onShowStats: onShowStats
            )
        )
        // Coming back from a game, or opening the app on a new day: re-read today.
        .onAppear(perform: refresh)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refresh() }
        }
        .sheet(isPresented: $isRulesShown) {
            HowToPlayView(onClose: { isRulesShown = false })
                .presentationBackground(Color.background)
                .presentationDragIndicator(.visible)
        }
    }

    private func refresh() {
        model.refreshToday()
        stats.refresh()
    }

    // MARK: View models → plain values

    private var screen: HomeScreen {
        let numbers = stats.stats
        return HomeScreen(
            phase: phase,
            dateLabel: Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()),
            today: today,
            streak: numbers.currentStreak,
            winPercent: numbers.winPercent,
            distribution: numbers.distribution,
            highlightRow: { if case .won(let guesses) = model.today { guesses - 1 } else { nil } }(),
            nextPuzzle: Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now)) ?? .now
        )
    }

    private var phase: HomeScreen.Phase {
        switch model.status {
        case .loading: .loading
        case .ready: .ready
        case .failed(let error): .failed(error.userMessage)
        }
    }

    private var today: HomeScreen.Today {
        switch model.today {
        case .notPlayed: .notPlayed
        case .inProgress(let guesses): .inProgress(guesses: guesses)
        case .won(let guesses): .won(guesses: guesses)
        case .lost(let answer): .lost(answer: answer)
        }
    }
}
