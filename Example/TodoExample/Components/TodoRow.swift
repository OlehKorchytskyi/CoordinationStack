import SwiftUI
import CoordinationStack

/// A reusable row. It does not know which screen shows a todo:
/// tapping it only reports `TodoRowEvent.selected`.
struct TodoRow: View {

    let todo: Todo

    @EnvironmentObject private var store: TodoStore

    // NAVIGATE USING EVENTS: emit an event, let a parent decide where to go.
    @Environment(\.navigate) private var navigate

    var body: some View {
        HStack(spacing: 12) {
            Button {
                store.toggle(todo.id)
            } label: {
                Image(systemName: todo.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(todo.isDone ? Color.green : Color.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(todo.isDone ? "Mark as not done" : "Mark as done")

            Button {
                navigate.after(event: TodoRowEvent.selected(todo.id))
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(todo.title)
                            .strikethrough(todo.isDone)
                            .foregroundStyle(todo.isDone ? .secondary : .primary)
                        Text(todo.tag)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}
