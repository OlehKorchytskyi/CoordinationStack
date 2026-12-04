# Popups in CoordinationStack

## Contents
- PopupProxy
- PopupContentPresenter
- Closing from deep inside a popup
- Patterns: toast, confirmation dialog, bottom menu
- Rules

## PopupProxy

`@Environment(\.popup)` shows one view in an overlay above the whole `CoordinationStack`, navigation bar included.

```swift
@Environment(\.popup) private var popup

// show
popup { geometry in          // GeometryProxy of the overlay
    MyPopup()
}

// show with a task that runs while the popup is visible
popup { _ in
    MyPopup()
} task: { [popup] in
    try? await Task.sleep(for: .seconds(2))
    popup.dismiss(nil)
}

// close; the completion runs after the popup is removed
popup.dismiss(nil)
popup.dismiss { print("closed") }
```

The `task` starts when the popup appears and is cancelled when it goes away, like SwiftUI's `.task`.

## PopupContentPresenter

Use it as the root of the popup's content to get an optional dimmed background and animated presentation and
dismissal. Add a `.transition` to the content to choose how it moves in and out.

```swift
PopupContentPresenter(
    dimmed: Bool,                                   // draw a dimmed background
    backgroundTapCancels: Bool = false,             // tapping the dimmed background cancels
    { presenter in /* content */ },                 // receives PopupContentPresenterProxy
    animatingPresentation: (() -> Void)? = nil,     // runs inside the presentation animation
    animatingDismissal: (() -> Void)? = nil,        // runs inside the dismissal animation
    onCancel: (() -> Void)? = nil,                  // after removal, only when cancelled
    onDismiss: (() -> Void)? = nil                  // after removal, dismissed or cancelled
)
```

The proxy passed to the content:

- `presenter.dismiss(_ completion:)`: the user finished. The completion runs after the closing animation.
- `presenter.cancel(_ completion:)`: the user backed out. Also calls `onCancel`.
- `presenter.size`, `presenter.safeAreaInsets`, …: forwarded from the overlay's `GeometryProxy`.

Once a popup uses `PopupContentPresenter`, every way of closing it plays the closing animation first:
`popup.dismiss(_:)`, a background tap, and presenting another popup.

## Closing from deep inside a popup

```swift
struct MenuItem: View {
    @Environment(\.popupPresenter) private var presenter   // PopupContentPresenterProxy?

    var body: some View {
        Button("Close") { presenter?.dismiss() }
    }
}
```

`\.popupPresenter` is `nil` outside a `PopupContentPresenter`.

## Patterns

### Toast that hides itself

```swift
struct Toast: View {
    let text: String

    var body: some View {
        PopupContentPresenter(dimmed: false) { _ in
            Text(text)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.thinMaterial, in: Capsule())
                .padding(.top, 8)
                .frame(maxWidth: .infinity)
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}

popup { _ in
    Toast(text: "Nice work! 🎉")
} task: { [popup] in
    try? await Task.sleep(for: .seconds(1.5))
    popup.dismiss(nil)
}
```

### Confirmation dialog

```swift
struct ConfirmDialog: View {
    let title: String
    let onConfirm: () -> Void

    var body: some View {
        PopupContentPresenter(dimmed: true, backgroundTapCancels: true) { presenter in
            VStack(spacing: 16) {
                Text(title).font(.headline)
                HStack(spacing: 12) {
                    Button("Cancel") { presenter.cancel() }
                        .buttonStyle(.bordered)
                    Button("Delete", role: .destructive) {
                        presenter.dismiss { onConfirm() }   // runs after the closing animation
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(24)
            .frame(maxWidth: 300)
            .background(.background, in: RoundedRectangle(cornerRadius: 20))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.scale(scale: 0.8).combined(with: .opacity))
        }
    }
}

// In the presenting screen
@Environment(\.popup) private var popup
@Environment(\.pop) private var pop

popup { _ in
    ConfirmDialog(title: "Delete todo?") {
        pop()                    // captured from this screen, not read inside the popup
        store.delete(todo.id)
    }
}
```

### Bottom menu that navigates

Popup content cannot push or present by itself. Run the navigation from a closure owned by the presenting screen,
after the popup has closed:

```swift
@Environment(\.popup) private var popup
@Environment(\.sheet) private var sheet

popup { _ in
    PopupContentPresenter(dimmed: true, backgroundTapCancels: true) { presenter in
        VStack {
            Button("Share") {
                presenter.dismiss { sheet { ShareView() } }
            }
            Button("Cancel") { presenter.cancel() }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .frame(maxHeight: .infinity, alignment: .bottom)
        .transition(.move(edge: .bottom))
    }
}
```

## Rules

- One popup per stack. Presenting a new one closes the current one first.
- Popup content starts with an empty coordination context except `\.popup` (and `\.popupPresenter` under a
  `PopupContentPresenter`). Don't read `\.push`, `\.sheet` or `\.navigate` inside it.
- Each stack has its own popup overlay. A popup shown from inside a sheet's `CoordinationStack` covers that sheet only.
- Prefer system `.alert` / `.confirmationDialog` when the standard look is fine. Use popups for custom UI.
