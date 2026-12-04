import SwiftUI
import CoordinationStack

/// Root screen of the app.
struct TodoListView: View {

    @EnvironmentObject private var store: TodoStore

    // SHEET: present a view modally.
    @Environment(\.sheet) private var sheet

    var body: some View {
        List {
            ForEach(store.todos) { todo in
                TodoRow(todo: todo)
            }
        }
        .overlay {
            if store.todos.isEmpty {
                Text("Nothing to do 🎉")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Todos")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    sheet {
                        NewTodoFlow()
                    }
                } label: {
                    Label("Add", systemImage: "plus")
                }
            }
        }
        // NAVIGATE USING EVENTS: `TodoRow` reports what happened, this screen decides where to go.
        //
        // The handler is attached inside the `CoordinationStack`, so it also handles events from rows
        // on screens pushed later (`TagView` reuses `TodoRow`).
        // It can also be attached above the `CoordinationStack`, like `appDestinations()` in `TodoExampleApp`.
        .handleComponentEvent(for: TodoRowEvent.self) { event, navigate in
            switch event {
            case .selected(let id):
                navigate.global(destination: AppDestination.todo(id), style: .push)
            }
        }
    }
}
