# ``CoordinationStack``

Push, present and pop SwiftUI views from anywhere in a navigation stack, without paths, flags or destination modifiers.

## Overview

`CoordinationStack` is a drop-in replacement for `NavigationStack`. Views inside it read navigation actions from the environment and call them with the view to show:

```swift
CoordinationStack {
    TodoListView()
}
```

```swift
struct TodoDetailView: View {
    let todo: Todo

    @Environment(\.push) private var push
    @Environment(\.sheet) private var sheet
    @Environment(\.popup) private var popup

    var body: some View {
        List {
            Button("Edit") { push { EditTodoView(todo: todo) } }
            Button("Share") { sheet { ShareView(todo: todo) } }
            Button("Delete") { popup { _ in ConfirmDialog { delete() } } }
        }
    }
}
```

For larger apps, describe screens as ``GlobalDestination`` values and let reusable views report ``ComponentEvent``s, so views never need to know which view comes next.

## Topics

### Essentials

- ``CoordinationStack/CoordinationStack``
- ``NavigationProxy``
- ``CoordinatorProxy``

### Push and pop

- ``PushProxy``
- ``PopProxy``

### Sheets

- ``SheetProxy``
- ``DismissRootProxy``

### Popups

- ``PopupProxy``
- ``PopupContentPresenter``
- ``PopupContentPresenterProxy``
- ``PopupDismissalOverride``

### Global destinations

- ``GlobalDestination``
- ``Navigation``
- ``NavigationPresenter``
- ``NavigateProxy``

### Component events

- ``ComponentEvent``
- ``EmitsNavigationEvent``
- ``EmitNavigationEventProxy``
