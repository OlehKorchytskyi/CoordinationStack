---
name: coordinationstack-direct-proxies
description: Explains how to push, pop, present sheets and full-screen sheets, show popups (toasts, dialogs) and dismiss a presented flow with the CoordinationStack Swift package's environment proxies (\.push, \.pop, \.sheet, \.fullScreenSheet, \.popup, \.dismissRoot, PopupContentPresenter). Use when writing or reviewing SwiftUI views inside a CoordinationStack that open or close screens, when a proxy asserts "outside of the CoordinationStack", or when building multi-step flows inside a sheet.
license: MIT
metadata:
  library: CoordinationStack
  repository: https://github.com/OlehKorchytskyi/CoordinationStack
---

# CoordinationStack direct proxies

Every view inside a `CoordinationStack` can read these actions from the environment and call them like functions.

| Environment key | Type | Calls |
|---|---|---|
| `\.push` | `PushProxy` | `push { View() }` |
| `\.pop` | `PopProxy` | `pop()`, `pop(toRoot: true)`, `pop.toRoot()` |
| `\.sheet` | `SheetProxy` | `sheet { View() }`, `sheet.dismiss()` |
| `\.fullScreenSheet` | `SheetProxy` | `fullScreenSheet { View() }`, `fullScreenSheet.dismiss()` |
| `\.popup` | `PopupProxy` | `popup { geometry in View() }`, `popup { _ in View() } task: { … }`, `popup.dismiss(nil)` |
| `\.dismissRoot` | `DismissRootProxy` | `dismissRoot()` |

All calls are `@MainActor`. Each proxy has a `supported` property that is `false` outside a `CoordinationStack`.

## Basic use

```swift
import SwiftUI
import CoordinationStack

struct TodoDetailView: View {
    let todo: Todo

    @Environment(\.push) private var push
    @Environment(\.pop) private var pop
    @Environment(\.sheet) private var sheet
    @Environment(\.fullScreenSheet) private var fullScreenSheet

    var body: some View {
        List {
            Button("Edit") { push { EditTodoView(todo: todo) } }
            Button("Share") { sheet { ShareView(todo: todo) } }
            Button("Focus mode") { fullScreenSheet { FocusView(todoID: todo.id) } }
            Button("Back to list") { pop.toRoot() }
        }
    }
}
```

- `push` takes the view itself. No `Hashable` value or `.navigationDestination` is needed.
- Declare only the proxies the view uses, as `private` environment properties.
- Capture a proxy in an escaping closure or a `Task` like any other value: `task: { [popup] in … }`.

## Choosing between direct proxies and `\.navigate`

- **Direct proxies**: the screen knows the concrete view it opens and how to show it. Simplest choice; use by default.
- **`\.navigate` + global destinations**: the caller should not know which view is behind a screen, the same
  screen is opened from many places in different styles, or a reusable component needs to navigate.
  See the `coordinationstack-global-navigation` skill.

## Sheets and nested stacks

Sheets, full-screen sheets and popups start with an **empty coordination context**. Inside a plain sheet,
`push`, `sheet` and the rest do nothing and assert in debug builds. To navigate inside a sheet, give it its own stack:

```swift
struct NewTodoFlow: View {
    @State private var step = 1

    var body: some View {
        CoordinationStack {
            TitleStep()
        }
        // Attached above the nested stack: reports how many screens are pushed on it.
        .coordinationStackPathCountChanged { count in
            step = (count ?? 0) + 1
        }
    }
}

struct TitleStep: View {
    @Environment(\.push) private var push
    @Environment(\.dismissRoot) private var dismissRoot

    var body: some View {
        Form { /* ... */ }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismissRoot() }      // closes the whole sheet
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Next") { push { TagStep() } }   // pushes inside the sheet
                }
            }
    }
}

// Presenting it:
sheet { NewTodoFlow() }
```

- `dismissRoot()` closes the sheet or full-screen sheet that hosts the current stack, from any pushed step.
  On the app's root stack, which no sheet hosts, it has nothing to close.
- A `CoordinationStack` placed directly inside another one, with no sheet in between, joins the outer stack.
  A screen can therefore wrap its content in `CoordinationStack` and work both when presented and when pushed.

## Getting the proxies in a closure

For small screens that don't deserve their own view type, the stack can hand its `NavigationProxy` to the root builder:

```swift
fullScreenSheet {
    CoordinationStack { navigate in
        VStack {
            Button("Close") { navigate.dismissRoot() }
            Button("More") { navigate.coordinator.push { MoreView() } }
        }
    }
}
```

`navigate.coordinator` is a `CoordinatorProxy` with `push`, `pop`, `sheet`, `fullScreenSheet`, `popup` and
`dismissRoot`, the same values as the environment keys. `navigate.pop(toRoot:)` and `navigate.dismissRoot()` are shortcuts.

## Popups

A popup is any view drawn above the whole stack, navigation bar included.

```swift
@Environment(\.popup) private var popup

popup { _ in
    Toast(text: "Saved")
} task: { [popup] in
    // Starts when the popup appears and is cancelled when it goes away.
    try? await Task.sleep(for: .seconds(1.5))
    popup.dismiss(nil)
}
```

For dimmed, animated dialogs wrap the content in `PopupContentPresenter`, and close with
`presenter.dismiss { … }` or `presenter.cancel()`. Details, the full initializer and more patterns are in
[references/popups.md](references/popups.md).

## Rules

1. Proxies only work inside a `CoordinationStack`. Outside one they do nothing and hit
   `assertionFailure("⚠️ Using <Proxy> outside of the CoordinationStack")` in debug builds.
2. One sheet, one full-screen sheet and one popup per stack at a time. Presenting a new one replaces the current
   one. If the current popup uses `PopupContentPresenter`, its closing animation plays first.
3. Sheet and popup content does not inherit the presenter's proxies. Sheets need their own `CoordinationStack`;
   popup content only gets `\.popup` and `\.popupPresenter`, so pass actions in as closures:

   ```swift
   popup { _ in
       ConfirmDialog(title: "Delete todo?") {
           pop()               // captured from the presenting screen
           store.delete(todo.id)
       }
   }
   ```
4. `pop()` on the root screen does nothing. `pop.toRoot()` removes every pushed screen at once.
5. Sheet presentation modifiers (`.presentationDetents`, `.interactiveDismissDisabled`) go on the content inside
   the `sheet { … }` closure.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Assertion "Using PushProxy outside of the CoordinationStack" inside a sheet | Sheet content has no stack | Wrap the sheet content in `CoordinationStack { … }` |
| Same assertion inside a popup | Popup content has no push context | Pass in a closure from the presenting screen and call it from `presenter.dismiss { … }` |
| `dismissRoot()` closes nothing | Called on the root stack, not inside a presented sheet | Use `pop()` / `pop.toRoot()` |
| Second sheet replaces the first one | One sheet per stack | Present the second sheet from the first sheet's own `CoordinationStack` |
| `coordinationStackPathCountChanged` never fires | Attached inside the stack's content, or the stack joined an outer stack (no sheet in between) | Attach it to the `CoordinationStack` view itself, on a stack that owns its path |
