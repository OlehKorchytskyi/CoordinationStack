import SwiftUI
import CoordinationStack

/// A two-step "new todo" flow, presented as a sheet.
///
/// Sheets start a new navigation context, so the flow has its own `CoordinationStack`:
/// screens inside the sheet can `push` and `pop`, and `dismissRoot` closes the whole sheet
/// from any step.
struct NewTodoFlow: View {

    @State private var draft: Todo
    @State private var pathCount = 0

    init(tag: String = Todo.tags[0]) {
        _draft = State(initialValue: Todo(title: "", tag: tag))
    }

    var body: some View {
        CoordinationStack {
            TitleStep(draft: $draft)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 6) {
                ProgressView(value: Double(pathCount + 1), total: 2)
                Text("Step \(pathCount + 1) of 2")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(.bar)
        }
        // PATH COUNT: observe how many screens are pushed on the nested stack.
        .coordinationStackPathCountChanged { count in
            pathCount = count ?? 0
        }
    }
}

private struct TitleStep: View {

    @Binding var draft: Todo

    @Environment(\.push) private var push
    @Environment(\.dismissRoot) private var dismissRoot

    var body: some View {
        Form {
            TextField("What needs to be done?", text: $draft.title)
            TextField("Notes", text: $draft.notes, axis: .vertical)
        }
        .navigationTitle("New Todo")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    // DISMISS ROOT: close the sheet that hosts this `CoordinationStack`.
                    dismissRoot()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Next") {
                    // PUSH inside the sheet.
                    push {
                        TagStep(draft: $draft)
                    }
                }
                .disabled(draft.title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }
}

private struct TagStep: View {

    @Binding var draft: Todo

    @EnvironmentObject private var store: TodoStore

    @Environment(\.dismissRoot) private var dismissRoot

    var body: some View {
        Form {
            Picker("Tag", selection: $draft.tag) {
                ForEach(Todo.tags, id: \.self) { Text($0) }
            }
            .pickerStyle(.inline)
        }
        .navigationTitle("Choose a Tag")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Add") {
                    store.add(draft)
                    // DISMISS ROOT from a pushed screen: closes the whole sheet, not just this step.
                    dismissRoot()
                }
            }
        }
    }
}
