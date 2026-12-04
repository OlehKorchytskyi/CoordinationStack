import CoordinationStack

/// Events reported by `TodoRow`.
///
/// The row only says *what happened*. The screen that owns the list decides *where to go*
/// in `.handleComponentEvent(for: TodoRowEvent.self)` (see `TodoListView`).
/// This keeps the row reusable: `TodoListView` and `TagView` both use it.
enum TodoRowEvent: ComponentEvent {
    case selected(Todo.ID)
}
