import SwiftUI
import CoordinationStack

struct EditTodoView: View {

    @State var todo: Todo

    @EnvironmentObject private var store: TodoStore

    @Environment(\.pop) private var pop

    var body: some View {
        Form {
            TextField("Title", text: $todo.title)
            TextField("Notes", text: $todo.notes, axis: .vertical)
            Picker("Tag", selection: $todo.tag) {
                ForEach(Todo.tags, id: \.self) { Text($0) }
            }
        }
        .navigationTitle("Edit")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    store.update(todo)
                    // POP: go back to the details screen.
                    pop()
                }
                .disabled(todo.title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }
}
