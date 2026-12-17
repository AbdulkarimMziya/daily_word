import SwiftUI

/// The app's navigation: Home at the root, today's game and the archive pushed from it,
/// past days pushed from the archive, and stats as a sheet. Owns no data, only routes.
struct RootView: View {
    let repository: PuzzleRepository
    let store: LocalStore

    enum Route: Hashable {
        case today
        case archive
        case day(Date)
    }

    @State private var path: [Route] = []
    @State private var isStatsShown = false

    var body: some View {
        NavigationStack(path: $path) {
            HomeView(
                repository: repository,
                store: store,
                onPlay: { path.append(.today) },
                onShowArchive: { path.append(.archive) },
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
}

private extension View {
    /// A slim bar with just the system back button above the game's own header.
    func gameNavigationBar() -> some View {
        navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.background, for: .navigationBar)
    }
}
