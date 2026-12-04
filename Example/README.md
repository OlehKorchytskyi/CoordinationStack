# Todos — a CoordinationStack example

A tiny SwiftUI to-do app that shows every way to navigate with **CoordinationStack**.

- iOS 16+, SwiftUI only
- Uses the package from this repository, so changes to the library show up right away

## Run it

Open `TodoExample.xcodeproj`, pick an iPhone simulator and press **Run**.

## A quick tour

Each section shows the idea in a few lines and points to the file where it lives.

### Start a stack

`CoordinationStack` replaces `NavigationStack`. Everything inside it can navigate.

```swift
CoordinationStack {
    TodoListView()
}
```

📄 `TodoExampleApp.swift`

### Push and pop

Tap a todo, then **Edit**. **Save** goes back.

```swift
@Environment(\.push) private var push
@Environment(\.pop) private var pop

push { EditTodoView(todo: todo) }
pop()
```

📄 `TodoDetailView.swift`, `EditTodoView.swift`

### Pop to root

Open a todo, tap its tag, open another todo, tap the tag again… then tap 🏠 to jump straight back to the list.

```swift
pop.toRoot()
```

📄 `TagView.swift`

### Sheet

Tap **+** on the list.

```swift
@Environment(\.sheet) private var sheet

sheet { NewTodoFlow() }
```

📄 `TodoListView.swift`

### Full-screen sheet

Open a todo and tap **Focus mode**.

```swift
@Environment(\.fullScreenSheet) private var fullScreenSheet

fullScreenSheet { FocusView(todoID: todo.id) }
```

📄 `TodoDetailView.swift`

### Overlay

Open a todo and tap **Delete** for a dialog, or **Mark as done** for a toast that hides itself.

```swift
@Environment(\.popup) private var popup

popup { _ in
    Toast(text: "Nice work! 🎉")
} task: {
    try? await Task.sleep(for: .seconds(1.5))
    popup.dismiss(nil)
}
```

📄 `TodoDetailView.swift`, `Popups.swift`

### Global destinations

Screens ask for a destination by value and choose how to show it. They never need to know which view is behind it.

```swift
// Describe the destinations
enum AppDestination: GlobalDestination {
    case todo(Todo.ID)
    case tag(String)
    case newTodo(tag: String)
}

// Build them in one place
.navigateGlobalDestination(for: AppDestination.self) { destination, present in
    switch destination {
    case .todo(let id): present { TodoDetailView(todoID: id) }
    // ...
    }
}

// Go there from anywhere, in any style
navigate.global(destination: AppDestination.tag("Work"), style: .push)
navigate.global(destination: AppDestination.newTodo(tag: "Work"), style: .sheet)
```

📄 `AppDestination.swift`, `TodoDetailView.swift`, `TagView.swift`

### Events

A reusable view reports *what happened*. The screen that owns it decides *where to go*.

```swift
// TodoRow
navigate.after(event: TodoRowEvent.selected(todo.id))

// TodoListView
.handleComponentEvent(for: TodoRowEvent.self) { event, navigate in
    switch event {
    case .selected(let id):
        navigate.global(destination: AppDestination.todo(id), style: .push)
    }
}
```

The same row is used on the tag screen, and its taps are still handled by `TodoListView`.

📄 `TodoRowEvent.swift`, `TodoRow.swift`, `TodoListView.swift`

## Bonus

### Navigation inside a sheet

A sheet starts fresh, so give it its own `CoordinationStack` to push screens inside it.
`dismissRoot` closes the whole sheet from any step.

```swift
CoordinationStack {
    TitleStep(draft: $draft)
}

// later, on step 2
dismissRoot()
```

📄 `NewTodoFlow.swift`

### Track how deep you are

The "Step 1 of 2" label in the new todo sheet reads the stack's path count.

```swift
.coordinationStackPathCountChanged { count in
    pathCount = count ?? 0
}
```

📄 `NewTodoFlow.swift`

### Get the navigator in a closure

Handy for small screens that don't need their own view type.

```swift
CoordinationStack { navigate in
    Button("Close") { navigate.dismissRoot() }
}
```

📄 `FocusView.swift`
