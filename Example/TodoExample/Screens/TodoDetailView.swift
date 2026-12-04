import SwiftUI
import CoordinationStack

struct TodoDetailView: View {

    let todoID: Todo.ID

    @EnvironmentObject private var store: TodoStore

    @Environment(\.push) private var push
    @Environment(\.pop) private var pop
    @Environment(\.fullScreenSheet) private var fullScreenSheet
    @Environment(\.popup) private var popup
    @Environment(\.navigate) private var navigate

    var body: some View {
        if let todo = store.todo(with: todoID) {
            content(for: todo)
        } else {
            Text("This todo was deleted.")
                .foregroundStyle(.secondary)
        }
    }

    private func content(for todo: Todo) -> some View {
        List {
            Section {
                Text(todo.title)
                    .font(.title2.weight(.semibold))
                if !todo.notes.isEmpty {
                    Text(todo.notes)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Tag") {
                Button {
                    // GLOBAL DESTINATION: this screen does not know how the tag screen is built.
                    // It asks for `AppDestination.tag` and chooses the style (push, sheet, fullScreenSheet).
                    navigate.global(destination: AppDestination.tag(todo.tag), style: .push)
                } label: {
                    Label("Show all “\(todo.tag)” todos", systemImage: "tag")
                }
            }

            Section {
                Button {
                    toggle(todo)
                } label: {
                    Label(
                        todo.isDone ? "Mark as not done" : "Mark as done",
                        systemImage: todo.isDone ? "arrow.uturn.backward.circle" : "checkmark.circle"
                    )
                }

                Button {
                    // FULL-SCREEN SHEET
                    fullScreenSheet {
                        FocusView(todoID: todo.id)
                    }
                } label: {
                    Label("Focus mode", systemImage: "scope")
                }

                Button(role: .destructive) {
                    confirmDeletion(of: todo)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    // PUSH
                    push {
                        EditTodoView(todo: todo)
                    }
                }
            }
        }
    }

    private func toggle(_ todo: Todo) {
        store.toggle(todo.id)
        guard !todo.isDone else { return }

        // OVERLAY (popup) without dimming, closed automatically by its `task`.
        popup { _ in
            Toast(text: "Nice work! 🎉")
        } task: { [popup] in
            try? await Task.sleep(for: .seconds(1.5))
            popup.dismiss(nil)
        }
    }

    private func confirmDeletion(of todo: Todo) {
        // OVERLAY (popup) with a dimmed background.
        popup { _ in
            ConfirmDialog(
                title: "Delete todo?",
                message: "“\(todo.title)” will be removed.",
                confirmTitle: "Delete"
            ) {
                // POP: go back to the previous screen.
                pop()
                store.delete(todo.id)
            }
        }
    }
}
