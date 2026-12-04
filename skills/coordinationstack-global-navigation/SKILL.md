---
name: coordinationstack-global-navigation
description: Explains value-based navigation in the CoordinationStack Swift package. Covers GlobalDestination enums registered with .navigateGlobalDestination(for:), opening them with navigate.global(destination:style:) as push, sheet or full-screen sheet, and ComponentEvent types emitted with navigate.after(event:) and handled with .handleComponentEvent(for:). Use when screens should open other screens without knowing their views, when reusable rows or cards need to trigger navigation, when replacing a router or deep-link handler, or when an "Unhandled navigation request" or "Unhandled component event" assertion fires.
license: MIT
metadata:
  library: CoordinationStack
  repository: https://github.com/OlehKorchytskyi/CoordinationStack
---

# Global destinations and component events

Two value-based tools on top of `@Environment(\.navigate)` (a `NavigationProxy`):

- **Global destinations**: describe screens as values, build their views in one place, and open them from any
  view in any presentation style.
- **Component events**: reusable views report *what happened*; the screen that owns them decides *where to go*.

## Global destinations

### 1. Describe the screens

```swift
import CoordinationStack

enum AppDestination: GlobalDestination {
    case todo(Todo.ID)
    case tag(String)
    case newTodo(tag: String)
}
```

- Use an enum, one case per screen. `GlobalDestination` has no requirements.
- Pass identifiers and small values, not models or bindings, so the destination is cheap to create and the
  destination view loads fresh data.
- Several destination types are fine (for example one per feature module). Each needs its own handler.

### 2. Build the views in one place

```swift
extension View {
    func appDestinations() -> some View {
        navigateGlobalDestination(for: AppDestination.self) { destination, present in
            switch destination {
            case .todo(let id):      present { TodoDetailView(todoID: id) }
            case .tag(let tag):      present { TagView(tag: tag) }
            case .newTodo(let tag):  present { NewTodoFlow(tag: tag) }
            }
        }
    }
}

@main
struct TodoApp: App {
    var body: some Scene {
        WindowGroup {
            CoordinationStack {
                TodoListView()
            }
            .appDestinations()            // above the root stack: app-wide
            .environmentObject(store)
        }
    }
}
```

`present` is a `NavigationPresenter`. Call it as a function, or call `present.present { … }`. It shows the view in the
style the caller asked for. Call it exactly once per destination. The handler only builds the view; it never
chooses the style.

### 3. Open them from anywhere

```swift
@Environment(\.navigate) private var navigate

navigate.global(destination: AppDestination.tag("Work"), style: .push)
navigate.global(destination: AppDestination.newTodo(tag: "Work"), style: .sheet)
navigate.global(destination: AppDestination.todo(id), style: .fullScreenSheet)
```

The presentation happens on the `CoordinationStack` that the calling view belongs to: inside a sheet's stack it
pushes inside the sheet.

A destination shown with `.sheet` or `.fullScreenSheet` is not wrapped in a stack automatically. If that screen
pushes, its view must contain its own `CoordinationStack`, as `NewTodoFlow` does. Wrapping the destination view's
body in `CoordinationStack` is safe in every style: when pushed, a stack directly inside another one joins it.

## Component events

### 1. Declare what can happen

```swift
enum TodoRowEvent: ComponentEvent {
    case selected(Todo.ID)
}
```

### 2. Emit from the reusable view

```swift
struct TodoRow: View {
    let todo: Todo
    @Environment(\.navigate) private var navigate

    var body: some View {
        Button(todo.title) {
            navigate.after(event: TodoRowEvent.selected(todo.id))
        }
    }
}
```

The row never knows which screen opens or how.

### 3. Handle in the owning screen

```swift
struct TodoListView: View {
    var body: some View {
        List(todos) { TodoRow(todo: $0) }
            .handleComponentEvent(for: TodoRowEvent.self) { event, navigate in
                switch event {
                case .selected(let id):
                    navigate.global(destination: AppDestination.todo(id), style: .push)
                }
            }
    }
}
```

The handler's `navigate` is `any Navigation`: it can only open global destinations. To push or present a
concrete view from an event, add a destination case for it.

Because this handler is attached inside the stack, it also handles `TodoRow` events on screens pushed later
(for example `TagView`, which reuses `TodoRow`).

## Where to attach handlers

Both modifiers follow the same rules:

- **Above** a `CoordinationStack`: serves that stack and every stack nested in its sheets, full-screen sheets and popups. Use for app-wide destinations.
- **Inside** a `CoordinationStack` (on its root screen): reported up to that stack, so it also serves screens pushed later. It does not reach stacks inside sheets presented from it.
- A handler above the stack wins over one inside it.
- A request with no handler for its type triggers an `assertionFailure` in debug builds that prints the modifier to add.

Edge cases and a placement checklist: [references/handler-placement.md](references/handler-placement.md).

## Choosing a tool

| Situation | Use |
|---|---|
| Screen opens one known view, in one place | `push { … }` / `sheet { … }` (see `coordinationstack-direct-proxies`) |
| Same screen opened from several places or in several styles | Global destination |
| Caller must not depend on the destination's module or view | Global destination |
| Reusable component (row, cell, card, button) triggers navigation | Component event, handled by the owning screen |
| Same component should navigate differently on different screens | Component event, with one handler per owning screen |
| Deep link or push notification opens a screen | Global destination; call `navigate.global` from a view that observes the link |

## Checklist for a new destination or event

- [ ] Type conforms to `GlobalDestination` / `ComponentEvent`
- [ ] Exactly one handler per type is reachable from every place that uses it (check sheets: they only see handlers attached above the root stack)
- [ ] Every `case` is handled in the `switch`, with no `default`, so new cases fail to compile until handled
- [ ] Destinations presented as sheets that push contain their own `CoordinationStack`
- [ ] Build, then trigger each case once to make sure no "Unhandled …" assertion fires
