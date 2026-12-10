import SwiftData
import SwiftUI

@main struct MyApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try LocalStore.makeContainer()
        } catch {
            fatalError("Couldn't open the on-device database: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }
}
