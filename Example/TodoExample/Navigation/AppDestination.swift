import SwiftUI
import CoordinationStack

/// Screens that any view in the app can navigate to without knowing which view implements them.
///
/// A view asks for a destination and picks the presentation style:
/// ```swift
/// navigate.global(destination: AppDestination.tag("Work"), style: .push)
/// ```
/// The views are created in one place: `View.appDestinations()`, attached in `TodoExampleApp`.
enum AppDestination: GlobalDestination {
    case todo(Todo.ID)
    case tag(String)
    case newTodo(tag: String)
}

extension View {
    /// Registers how every `AppDestination` is built.
    ///
    /// Attached above the root `CoordinationStack`, so it is also available inside
    /// sheets and full-screen sheets that have their own `CoordinationStack`.
    func appDestinations() -> some View {
        navigateGlobalDestination(for: AppDestination.self) { destination, present in
            // `present` shows the view in the style the caller asked for: push, sheet or full-screen sheet.
            switch destination {
            case .todo(let id):
                present { TodoDetailView(todoID: id) }
            case .tag(let tag):
                present { TagView(tag: tag) }
            case .newTodo(let tag):
                present { NewTodoFlow(tag: tag) }
            }
        }
    }
}
