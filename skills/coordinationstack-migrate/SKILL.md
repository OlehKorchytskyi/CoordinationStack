---
name: coordinationstack-migrate
description: Migrates a SwiftUI app from NavigationStack / NavigationView, NavigationLink, navigationDestination, NavigationPath, .sheet(isPresented:) and .fullScreenCover to the CoordinationStack Swift package (push, pop, sheet, fullScreenSheet, popup, dismissRoot, global destinations). Use when the user asks to adopt CoordinationStack, replace NavigationStack, remove navigation @State flags or destination modifiers, or convert a screen or flow to CoordinationStack.
license: MIT
metadata:
  library: CoordinationStack
  repository: https://github.com/OlehKorchytskyi/CoordinationStack
---

# Migrate from NavigationStack to CoordinationStack

`CoordinationStack` is a drop-in replacement for `NavigationStack`. Views inside it read navigation actions
from the environment (`\.push`, `\.pop`, `\.sheet`, `\.fullScreenSheet`, `\.popup`, `\.dismissRoot`, `\.navigate`)
and call them directly. No path, `@State` flag or destination modifier is needed in the presenting view.

Requirements: iOS 16+, Swift 5.9+, Xcode 16+.

## Workflow

Copy this checklist and keep it updated while migrating:

```
- [ ] 1. Inventory navigation code
- [ ] 2. Check for blockers
- [ ] 3. Add the package
- [ ] 4. Replace the root container(s)
- [ ] 5. Migrate screen by screen, building after each
- [ ] 6. Clean up leftovers
- [ ] 7. Verify every flow
```

### 1. Inventory

Search the project and group the hits by screen:

```bash
grep -rnE 'NavigationStack|NavigationView|NavigationLink|navigationDestination|NavigationPath|\.sheet\(|\.fullScreenCover\(|Environment\(\\\.dismiss\)|isPresented' --include='*.swift' .
```

For each screen note: what it pushes, what it presents modally, how it goes back, and who owns the
navigation state (a `@State` path, a router object, a view model…).

### 2. Blockers: stop and ask the user first

CoordinationStack does not expose its navigation path. Tell the user before migrating any flow that:

- restores navigation state from a `Codable` `NavigationPath` (state restoration, handoff),
- builds or rewrites the path from outside the views (deep links that set `path = [...]`, a router that owns `NavigationPath`),
- needs more than one sheet stacked from the same screen at the same time.

Deep links that open *one* screen can usually become a global destination (see `coordinationstack-global-navigation`).

### 3. Add the package

Swift Package Manager URL: `https://github.com/OlehKorchytskyi/CoordinationStack` (from `1.0.0`), product
`CoordinationStack`. Add `import CoordinationStack` to every file that uses it.

### 4. Replace the root container

```swift
// Before
NavigationStack(path: $path) {
    HomeView()
        .navigationDestination(for: Route.self) { route in ... }
}

// After
CoordinationStack {
    HomeView()
}
```

`.navigationTitle`, `.toolbar` and other per-screen modifiers stay unchanged.

### 5. Migrate screen by screen

Use [references/api-mapping.md](references/api-mapping.md) for every pattern (links, paths, sheets,
full-screen covers, `dismiss`, nested stacks in sheets, custom overlays) with before/after code.

The most common changes:

| SwiftUI | CoordinationStack |
|---|---|
| `NavigationLink { Detail() } label: { … }` | `Button { push { Detail() } } label: { … }` |
| `NavigationLink(value:)` + `.navigationDestination(for:)` | `push { Detail(item) }`, or a `GlobalDestination` |
| `path.removeLast()` | `pop()` |
| `path.removeLast(path.count)` / `path = NavigationPath()` | `pop.toRoot()` |
| `@State var showX` + `.sheet(isPresented:)` | `sheet { X() }` |
| `.fullScreenCover(isPresented:)` | `fullScreenSheet { X() }` |
| `\.dismiss` in a pushed screen | `pop()` |
| `.sheet { NavigationStack { A() } }` | `sheet { CoordinationStack { A() } }` |
| `\.dismiss` in a multi-step sheet | `dismissRoot()` |

Migration can be incremental: the stack is a `NavigationStack(path:)` underneath, so screens that still use
`NavigationLink(value:)` with `.navigationDestination(for:)` keep working while others are converted.
`NavigationLink(destination:)` pushes are not part of the path, so `pop()` cannot remove them: convert those first.

When a screen pushes the same destination from several places, or a reusable component (row, cell, card)
navigates, prefer global destinations and component events over `push`. See the
`coordinationstack-global-navigation` skill.

Build after every screen.

### 6. Clean up

- Delete `@State` presentation flags, `selectedItem` optionals, `NavigationPath` state and router code that no
  longer drive anything.
- Delete `.navigationDestination` modifiers whose links were all converted.
- Keep system `.alert` and `.confirmationDialog` as they are. Only custom overlays move to `popup`.

### 7. Verify

- The project builds with no new warnings.
- Run every migrated flow: push, back (button and swipe), pop to root, sheet open and close, multi-step sheet, full-screen sheet.
- No proxy is called outside a `CoordinationStack`. That triggers an `assertionFailure` in debug builds
  ("⚠️ Using PushProxy outside of the CoordinationStack"). The usual cause is a sheet whose content is
  missing its own `CoordinationStack`.

## Rules to keep in mind

- Sheets, full-screen sheets and popups start with an **empty coordination context**. To push inside a sheet,
  wrap the sheet's content in its own `CoordinationStack`.
- One sheet, one full-screen sheet and one popup per stack at a time. Presenting a new one replaces the current one.
- A `CoordinationStack` placed directly inside another one (no sheet in between) joins the outer stack. Nesting is
  harmless, so a screen can wrap itself in `CoordinationStack` and work both as a root and when pushed.
- `dismissRoot()` closes the sheet or full-screen sheet that hosts the stack, however many screens were pushed in it.
- Popup content can only use `\.popup` and `\.popupPresenter`. Pass actions into the popup as closures captured by the presenting screen.

For direct proxy usage see the `coordinationstack-direct-proxies` skill. For value-based navigation see
`coordinationstack-global-navigation`.
