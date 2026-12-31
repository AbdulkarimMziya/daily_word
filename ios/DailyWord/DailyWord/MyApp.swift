import SwiftData
import SwiftUI

@main struct MyApp: App {
    let container: ModelContainer
    let store: LocalStore
    let repository: PuzzleRepository

    init() {
        let container: ModelContainer
        do {
            container = try LocalStore.makeContainer()
        } catch {
           
            fatalError("Couldn't open the on-device database: \(error)")
        }
        self.container = container
        // One store for the whole app, shared by the repository and the screens.
        let store = LocalStore(container: container)
        // Before the repository exists, so it can never hand out an old NYT puzzle.
        PuzzleSource.clearOldPuzzles(in: store)
        self.store = store
        repository = PuzzleRepository(api: APIClient.live(), store: store)
    }

    var body: some Scene {
        WindowGroup {
            RootView(repository: repository, store: store)
                .preferredColorScheme(.dark)
                .task {
                    // Wake first: on a cold start the server takes up to a minute, and the
                    // prefetch would otherwise sit through that alone.
                    await repository.wakeServer()
                    await repository.refreshWordListsIfChanged()
                    await repository.prefetchTomorrow()
                }
        }
        .modelContainer(container)
    }
}
