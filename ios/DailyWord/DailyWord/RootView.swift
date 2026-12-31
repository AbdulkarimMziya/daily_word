import SwiftUI

/// The app's navigation: the splash on top until loading finishes, Home at the root,
/// today's game, practice and the archive pushed from it, past days pushed from the archive, and
/// stats as a sheet.
struct RootView: View {
    let repository: PuzzleRepository
    let store: LocalStore

    enum Route: Hashable {
        case today
        case practice
        case archive
        case day(Date)
    }

    @State private var path: [Route] = []
    @State private var isStatsShown = false
    /// Shared by the splash (to know when to leave) and Home (to show the result).
    @State private var start: StartViewModel
    @State private var isSplashShown = true

    init(repository: PuzzleRepository, store: LocalStore) {
        self.repository = repository
        self.store = store
        _start = State(initialValue: StartViewModel(repository: repository, store: store))
    }

    var body: some View {
        ZStack {
            navigation
            if isSplashShown {
                SplashView(isWaiting: start.status == .loading)
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .task { await hideSplashWhenReady() }
    }

    private var navigation: some View {
        NavigationStack(path: $path) {
            HomeView(
                model: start,
                store: store,
                onPlay: { path.append(.today) },
                onShowArchive: { path.append(.archive) },
                onPractice: { path.append(.practice) },
                onShowStats: { isStatsShown = true }
            )
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .today:
                    GameView(repository: repository, store: store,
                             onShowStats: { isStatsShown = true },
                             onDone: { path.removeAll() })
                        .gameNavigationBar()
                case .practice:
                    GameView(repository: repository, store: store, isPractice: true,
                             onDone: { path.removeAll() })
                        .gameNavigationBar()
                case .archive:
                    ArchiveView(store: store, onOpen: { path.append(.day($0)) })
                case .day(let date):
                    GameView(repository: repository, store: store, date: date,
                             onDone: { _ = path.popLast() })
                        .gameNavigationBar()
                }
            }
        }
        .tint(Color.textPrimary)
        .sheet(isPresented: $isStatsShown) {
            StatsView(store: store)
                .presentationBackground(Color.background)
                .presentationDragIndicator(.visible)
        }
    }

    /// Hides the splash once loading has finished, ready or failed (Home shows the
    /// error), but never sooner than 0.7 s, so a fast launch doesn't flicker.
    private func hideSplashWhenReady() async {
        async let minimum: Void? = try? Task.sleep(for: .milliseconds(700))
        await start.prepare()
        _ = await minimum
        withAnimation(.easeOut(duration: 0.3)) { isSplashShown = false }
    }
}

private extension View {
    /// A slim bar with just the system back button above the game's own header.
    func gameNavigationBar() -> some View {
        navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.background, for: .navigationBar)
    }
}
