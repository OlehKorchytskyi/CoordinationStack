# SwiftUI navigation → CoordinationStack: before and after

## Contents
- Root container
- NavigationLink with a destination view
- Value-based links and navigationDestination
- Programmatic paths
- Going back with dismiss
- Sheets
- Full-screen covers
- Multi-step flows inside a sheet
- Item-driven sheets (`.sheet(item:)`)
- Custom overlays, toasts and dialogs
- Router / coordinator objects
- Reading the stack depth

## Root container

```swift
// Before
NavigationStack {
    HomeView()
}

// After
import CoordinationStack

CoordinationStack {
    HomeView()
}
```

`NavigationView` (deprecated) maps the same way. For a split view on iPad keep `NavigationSplitView` and put a
`CoordinationStack` in the detail column.

## NavigationLink with a destination view

```swift
// Before
NavigationLink {
    ProfileView(user: user)
} label: {
    Text(user.name)
}

// After
@Environment(\.push) private var push

Button {
    push { ProfileView(user: user) }
} label: {
    Text(user.name)
}
```

Inside a `List`, a `Button` has no disclosure chevron. Add one to the label if the design needs it:

```swift
HStack {
    Text(user.name)
    Spacer()
    Image(systemName: "chevron.right")
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.tertiary)
}
.contentShape(Rectangle())
```

## Value-based links and navigationDestination

```swift
// Before
List(items) { item in
    NavigationLink(value: item) { Text(item.title) }
}
.navigationDestination(for: Item.self) { item in
    ItemDetail(item: item)
}

// After: push the view directly
@Environment(\.push) private var push

List(items) { item in
    Button(item.title) {
        push { ItemDetail(item: item) }
    }
}
```

If many screens link to the same destination, or the rows are a reusable component, use a global destination
and a component event instead (see the `coordinationstack-global-navigation` skill):

```swift
enum AppDestination: GlobalDestination {
    case item(Item.ID)
}

// once, above the root CoordinationStack
.navigateGlobalDestination(for: AppDestination.self) { destination, present in
    switch destination {
    case .item(let id): present { ItemDetail(itemID: id) }
    }
}

// anywhere
@Environment(\.navigate) private var navigate
navigate.global(destination: AppDestination.item(item.id), style: .push)
```

## Programmatic paths

```swift
// Before
@State private var path = NavigationPath()

path.append(Route.settings)   // push
path.removeLast()             // back one
path.removeLast(path.count)   // back to root

// After
@Environment(\.push) private var push
@Environment(\.pop) private var pop

push { SettingsView() }
pop()
pop.toRoot()
```

There is no public path. If the code sets the whole path at once (`path = [a, b, c]`), restores it from
`Codable` data, or reads its contents, stop and ask the user: that flow may need to stay on `NavigationStack`.

## Going back with dismiss

```swift
// Before (a pushed screen)
@Environment(\.dismiss) private var dismiss
Button("Save") { save(); dismiss() }

// After
@Environment(\.pop) private var pop
Button("Save") { save(); pop() }
```

SwiftUI's `\.dismiss` still works, but `pop()` states the intent, and `pop.toRoot()` is there when a flow
must unwind completely.

## Sheets

```swift
// Before
@State private var isAdding = false

Button("Add") { isAdding = true }
    .sheet(isPresented: $isAdding) {
        AddItemView()
    }

// After
@Environment(\.sheet) private var sheet

Button("Add") {
    sheet { AddItemView() }
}
```

Closing it:

- from the presenting screen: `sheet.dismiss()`;
- from inside the sheet: SwiftUI's `\.dismiss`, or `dismissRoot()` if the sheet content has its own `CoordinationStack`.

Sheet modifiers such as `.presentationDetents` go inside the closure, on the sheet's content:

```swift
sheet {
    FilterView()
        .presentationDetents([.medium, .large])
}
```

## Full-screen covers

```swift
// Before
.fullScreenCover(isPresented: $isPlaying) { PlayerView() }

// After
@Environment(\.fullScreenSheet) private var fullScreenSheet

fullScreenSheet { PlayerView() }
fullScreenSheet.dismiss()
```

## Multi-step flows inside a sheet

```swift
// Before
.sheet(isPresented: $isOnboarding) {
    NavigationStack {
        StepOne()   // NavigationLink to StepTwo, StepTwo calls an injected `close` closure
    }
}

// After
sheet {
    CoordinationStack {
        StepOne()
    }
}

struct StepOne: View {
    @Environment(\.push) private var push
    @Environment(\.dismissRoot) private var dismissRoot

    var body: some View {
        Form { /* ... */ }
            .toolbar {
                Button("Cancel") { dismissRoot() }
                Button("Next") { push { StepTwo() } }
            }
    }
}

struct StepTwo: View {
    @Environment(\.dismissRoot) private var dismissRoot

    var body: some View {
        Button("Finish") { dismissRoot() }   // closes the whole sheet, not just this step
    }
}
```

Without the inner `CoordinationStack`, `push` inside the sheet does nothing and asserts in debug builds.

## Item-driven sheets (`.sheet(item:)`)

```swift
// Before
@State private var editing: Item?

Button("Edit") { editing = item }
    .sheet(item: $editing) { item in EditItemView(item: item) }

// After
@Environment(\.sheet) private var sheet

Button("Edit") {
    sheet { EditItemView(item: item) }
}
```

The `editing` state can be deleted unless something else reads it.

## Custom overlays, toasts and dialogs

Custom `ZStack` / `.overlay` dialogs driven by a `@State` flag can become popups, drawn above the whole stack
including the navigation bar:

```swift
// Before
@State private var showSaved = false

content
    .overlay(alignment: .top) {
        if showSaved { Toast(text: "Saved") }
    }

// After
@Environment(\.popup) private var popup

popup { _ in
    Toast(text: "Saved")
} task: { [popup] in
    try? await Task.sleep(for: .seconds(1.5))
    popup.dismiss(nil)
}
```

For dimmed, animated dialogs use `PopupContentPresenter` (see the `coordinationstack-direct-proxies` skill).
Leave system `.alert` and `.confirmationDialog` unchanged.

## Router / coordinator objects

An `ObservableObject` router that owns `NavigationPath` and exposes `goTo(_:)` usually becomes:

- an `enum …: GlobalDestination` with one case per route;
- one `.navigateGlobalDestination(for:)` attached above the root `CoordinationStack` that builds the views;
- `navigate.global(destination:style:)` at call sites, where `style` is `.push`, `.sheet` or `.fullScreenSheet`.

The router object and its environment injection can then be deleted.

## Reading the stack depth

```swift
// Before
Text("Step \(path.count + 1) of 3")

// After: attach above the CoordinationStack you observe
@State private var depth = 0

CoordinationStack {
    StepOne()
}
.coordinationStackPathCountChanged { count in
    depth = count ?? 0
}
```
