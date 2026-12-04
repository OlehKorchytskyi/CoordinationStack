import SwiftUI
import CoordinationStack

/// Todos with one tag. Reached with List → Details → Tag, and can go deeper:
/// tapping a row pushes its details, which can push another tag, and so on.
struct TagView: View {

    let tag: String

    @EnvironmentObject private var store: TodoStore

    @Environment(\.pop) private var pop
    @Environment(\.navigate) private var navigate

    var body: some View {
        List {
            ForEach(store.todos(tagged: tag)) { todo in
                // Same row as on the list screen; its events are handled by `TodoListView`.
                TodoRow(todo: todo)
            }
        }
        .navigationTitle(tag)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    // GLOBAL DESTINATION presented as a sheet.
                    navigate.global(destination: AppDestination.newTodo(tag: tag), style: .sheet)
                } label: {
                    Label("Add", systemImage: "plus")
                }
            }
            ToolbarItem(placement: .bottomBar) {
                Button {
                    // POP TO ROOT: remove every pushed screen at once.
                    pop.toRoot()
                } label: {
                    Label("Back to all todos", systemImage: "house")
                        .labelStyle(.titleAndIcon)
                }
            }
        }
    }
}
