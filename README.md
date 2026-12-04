# CoordinationStack

Push, present and pop SwiftUI views from anywhere in a navigation stack, without paths, `@State` flags or destination modifiers.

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

    var body: some View {
        Button("Edit") {
            push { EditTodoView(todo: todo) }
        }
        Button("Share") {
            sheet { ShareView(todo: todo) }
        }
    }
}
```

- **Drop-in** replacement for `NavigationStack`.
- **Push, pop, sheets, full-screen sheets and popups**, all from the environment.
- **Global destinations**: open screens by value, in any presentation style, from any view.
- **Component events**: reusable views say *what happened*, the screen that owns them decides *where to go*.
- **Popups** over the whole stack, with dimming and animated dismissal built in.

## Requirements

- iOS 16+
- Swift 5.9+, Xcode 16+

## Installation

Add the package with Swift Package Manager.

In Xcode: **File ▸ Add Package Dependencies…** and enter:

```
https://github.com/OlehKorchytskyi/CoordinationStack
```

Or in `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/OlehKorchytskyi/CoordinationStack", from: "1.0.0")
],
targets: [
    .target(name: "MyApp", dependencies: ["CoordinationStack"])
]
```

## Usage

### Start a stack

Replace `NavigationStack` with `CoordinationStack`. Every view inside it can navigate.

```swift
import SwiftUI
import CoordinationStack

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            CoordinationStack {
                HomeView()
            }
        }
    }
}
```

Views read these actions from the environment:

| Key | What it does |
|---|---|
| `\.push` | Pushes a view onto the stack. |
| `\.pop` | Goes back one screen, or to the root. |
| `\.sheet` | Presents or dismisses a sheet. |
| `\.fullScreenSheet` | Presents or dismisses a full-screen sheet. |
| `\.popup` | Shows or dismisses a popup over the whole stack. |
| `\.dismissRoot` | Closes the sheet that hosts the stack. |
| `\.navigate` | Global destinations, component events and all of the above. |

### Push and pop

Pass the view itself. No `Hashable` value or `navigationDestination` is needed.

```swift
@Environment(\.push) private var push
@Environment(\.pop) private var pop

push { EditTodoView(todo: todo) }

pop()          // back one screen
pop.toRoot()   // back to the root view
```

### Sheets and full-screen sheets

```swift
@Environment(\.sheet) private var sheet
@Environment(\.fullScreenSheet) private var fullScreenSheet

sheet { NewTodoView() }
fullScreenSheet { FocusView(todo: todo) }

sheet.dismiss()
```

Each stack shows one sheet and one full-screen sheet at a time. Presenting a new one replaces the current one.

### Navigation inside a sheet

A sheet starts fresh. Give it its own `CoordinationStack` to push screens inside it, and use `dismissRoot` to close the whole sheet from any step:

```swift
struct NewTodoFlow: View {
    var body: some View {
        CoordinationStack {
            TitleStep()
        }
    }
}

struct TitleStep: View {
    @Environment(\.push) private var push
    @Environment(\.dismissRoot) private var dismissRoot

    var body: some View {
        Form { /* ... */ }
            .toolbar {
                Button("Cancel") { dismissRoot() }
                Button("Next") { push { TagStep() } }
            }
    }
}
```

A `CoordinationStack` placed directly inside another one (with no sheet in between) simply joins the outer stack.

### Popups

A popup is any view drawn above the whole stack, navigation bar included: dialogs, toasts, menus. The closure receives the overlay's `GeometryProxy`.

```swift
@Environment(\.popup) private var popup

popup { container in
    Toast(text: "Saved")
} task: {
    // Starts when the popup appears and is cancelled when it goes away.
    try? await Task.sleep(for: .seconds(1.5))
    popup.dismiss(nil)
}
```

Wrap the content in `PopupContentPresenter` to get a dimmed background and animated presentation and dismissal. Its proxy closes the popup with `dismiss` (done) or `cancel` (backed out), and both can run code after the closing animation:

```swift
struct ConfirmDialog: View {
    let onConfirm: () -> Void

    var body: some View {
        PopupContentPresenter(dimmed: true, backgroundTapCancels: true) { presenter in
            VStack(spacing: 16) {
                Text("Delete this todo?")
                    .font(.headline)
                HStack {
                    Button("Cancel") { presenter.cancel() }
                    Button("Delete", role: .destructive) {
                        presenter.dismiss { onConfirm() }
                    }
                }
            }
            .padding(24)
            .background(.background, in: RoundedRectangle(cornerRadius: 20))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.scale(scale: 0.8).combined(with: .opacity))
        }
    }
}

popup { _ in
    ConfirmDialog { store.delete(todo) }
}
```

Views deep inside a popup can close it with `@Environment(\.popupPresenter)`. Each stack shows one popup at a time: presenting a new one closes the current one first, closing animation included.

### Global destinations

Describe your screens as values. Views ask for a destination and choose how to show it; they never need to know which view is behind it.

```swift
enum AppDestination: GlobalDestination {
    case todo(Todo.ID)
    case tag(String)
    case newTodo(tag: String)
}
```

Build the views in one place:

```swift
CoordinationStack {
    TodoListView()
}
.navigateGlobalDestination(for: AppDestination.self) { destination, present in
    switch destination {
    case .todo(let id):      present { TodoDetailView(todoID: id) }
    case .tag(let tag):      present { TagView(tag: tag) }
    case .newTodo(let tag):  present { NewTodoFlow(tag: tag) }
    }
}
```

Go there from anywhere, in any style:

```swift
@Environment(\.navigate) private var navigate

navigate.global(destination: AppDestination.tag("Work"), style: .push)
navigate.global(destination: AppDestination.newTodo(tag: "Work"), style: .sheet)
navigate.global(destination: AppDestination.todo(id), style: .fullScreenSheet)
```

Where to attach the handler:

- **Above** a `CoordinationStack`: it serves that stack and every stack nested in its sheets and popups. Use this for app-wide destinations.
- **Inside** a `CoordinationStack`: it serves that stack, including screens pushed later.

A handler above the stack wins over one inside it. Asking for a destination type with no handler triggers an assertion in debug builds.

### Component events

Keep reusable views free of navigation. They report *what happened*; the screen that owns them decides *where to go*.

```swift
enum TodoRowEvent: ComponentEvent {
    case selected(Todo.ID)
}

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

Because the handler is attached inside the stack, it also handles rows on screens pushed later. The same placement rules as global destinations apply.

### Track the stack depth

Observe how many screens are pushed on a nested stack, for example to show progress in a multi-step flow:

```swift
CoordinationStack {
    TitleStep()
}
.coordinationStackPathCountChanged { count in
    step = (count ?? 0) + 1
}
```

### Get the navigator in a closure

For small screens that don't need their own view type:

```swift
CoordinationStack { navigate in
    Button("Close") { navigate.dismissRoot() }
}
```

`navigate.coordinator` gives access to `push`, `pop`, `sheet`, `fullScreenSheet`, `popup` and `dismissRoot` as well.

## Example app

[`Example/`](Example) contains **Todos**, a small app that uses every feature above. Open `Example/TodoExample.xcodeproj` and run it on an iPhone simulator. Its [README](Example/README.md) points to the file behind each feature.

## Agent skills

[`skills/`](skills) contains [Agent Skills](https://agentskills.io) that teach coding agents such as Claude Code,
Codex and Cursor to migrate from `NavigationStack`, to use the environment proxies, and to set up global
destinations and component events. Install them with:

```bash
npx skills add OlehKorchytskyi/CoordinationStack
```

Or copy the folders into your project's `.claude/skills/` or `.agents/skills/`. See [skills/README.md](skills/README.md).

## Documentation

Every public type is documented in the source. To browse it in Xcode, choose **Product ▸ Build Documentation**.

## License

CoordinationStack is available under the MIT license. See [LICENSE](LICENSE) for details.
