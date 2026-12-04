import Foundation

/// In-memory storage for the example. Shared with every screen through `.environmentObject(_:)`.
@MainActor
final class TodoStore: ObservableObject {

    @Published private(set) var todos: [Todo] = [
        Todo(title: "Buy groceries", notes: "Milk, eggs, bread", tag: "Home"),
        Todo(title: "Water the plants", tag: "Home", isDone: true),
        Todo(title: "Prepare the demo", notes: "Show every navigation style", tag: "Work"),
        Todo(title: "Review pull request", tag: "Work"),
        Todo(title: "Book a dentist appointment", tag: "Personal"),
    ]

    func todo(with id: Todo.ID) -> Todo? {
        todos.first { $0.id == id }
    }

    func todos(tagged tag: String) -> [Todo] {
        todos.filter { $0.tag == tag }
    }

    func add(_ todo: Todo) {
        todos.append(todo)
    }

    func update(_ todo: Todo) {
        guard let index = todos.firstIndex(where: { $0.id == todo.id }) else { return }
        todos[index] = todo
    }

    func toggle(_ id: Todo.ID) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].isDone.toggle()
    }

    func delete(_ id: Todo.ID) {
        todos.removeAll { $0.id == id }
    }
}
