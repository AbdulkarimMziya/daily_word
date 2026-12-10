import SwiftData
import SwiftUI

@main struct MyApp: App {
    let container: ModelContainer
    let repository: PuzzleRepository

    init() {
        let container: ModelContainer
        do {
            container = try LocalStore.makeContainer()
        } catch {
           
            fatalError("Couldn't open the on-device database: \(error)")
        }
        self.container = container
        repository = PuzzleRepository(api: APIClient.live(), store: LocalStore(container: container))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    // Wake first: on a cold start the server takes up to a minute, and the
                    // prefetch would otherwise sit through that alone.
                    await repository.wakeServer()
                    await repository.prefetchTomorrow()
                }
        }
        .modelContainer(container)
    }
}
