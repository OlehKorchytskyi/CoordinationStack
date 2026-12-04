import SwiftUI
import CoordinationStack

@main
struct TodoExampleApp: App {

    @StateObject private var store = TodoStore()

    var body: some Scene {
        WindowGroup {
            // `CoordinationStack` replaces `NavigationStack`.
            // Views inside it read `push`, `pop`, `sheet`, `fullScreenSheet`, `popup`,
            // `dismissRoot` and `navigate` from the environment.
            CoordinationStack {
                TodoListView()
            }
            // Global destinations: every screen can open `AppDestination`s by value.
            .appDestinations()
            .environmentObject(store)
        }
    }
}
