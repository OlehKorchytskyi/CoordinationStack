# Handler placement for global destinations and component events

`.navigateGlobalDestination(for:_:)` and `.handleComponentEvent(for:_:)` register a handler for one type. Where the
modifier is attached decides which requests it can serve.

## How a request is resolved

When a view calls `navigate.global(destination:style:)` or `navigate.after(event:)`, the `CoordinationStack` that
the view belongs to looks for a handler for the value's type:

1. Handlers attached **above** that stack: passed down through the environment, so they also reach stacks
   nested inside sheets, full-screen sheets and popups.
2. Handlers attached **inside** that stack, on its root content: reported up to the stack.
3. Neither: `assertionFailure` in debug builds, with a message that shows the modifier to add. Nothing happens in release builds.

A handler found in step 1 always wins over one found in step 2.

The view is then presented on the stack the request came from. A destination opened with `.push` from inside a
sheet's stack is pushed inside the sheet.

## Placement table

| Attached to | Serves the root stack | Serves screens pushed later | Serves stacks inside sheets / popups |
|---|---|---|---|
| The view that contains the root `CoordinationStack` (above it) | yes | yes | yes |
| The root screen inside the stack | yes | yes | no |
| A pushed screen | not guaranteed: attach on the root screen or above the stack instead | | |
| The content of a sheet's own `CoordinationStack` | only that sheet's stack | in that sheet | stacks nested in that sheet's sheets: no |
| Above a sheet's `CoordinationStack` (in the sheet's root view) | that sheet's stack | in that sheet | yes, below that sheet |

## Recommended setup

- **App-wide destinations**: one `.navigateGlobalDestination(for:)` per destination type, attached directly above
  the root `CoordinationStack`, usually through a `View` extension such as `.appDestinations()`.
- **Feature-local destinations**: attach above the feature's own `CoordinationStack` (for example inside the root
  view of a sheet flow), so they don't leak to the rest of the app.
- **Component events**: attach on the screen that owns the components, inside the stack, so the screen decides
  where its rows go. Attach above the stack only when the reaction is the same app-wide.

## Pitfalls

- **Destinations used from a sheet.** A sheet's stack only sees handlers attached above some stack it is nested
  in. A handler attached inside the root stack (for example on the root screen) does not reach it, and the
  assertion fires from inside the sheet. Move the handler above the root stack.
- **Popups.** Popup content has no `\.navigate`, so it cannot emit events or open destinations unless it contains
  its own `CoordinationStack`. Prefer passing a closure from the presenting screen.
- **Handlers on pushed screens.** Inside handlers are meant for the stack's root content. Don't rely on a
  handler attached to a pushed screen; attach it on the root screen or above the stack.
- **Two handlers for one type inside the same stack**: only one is used, and which one is not defined.
  Register each type once per stack.
- **Type identity.** Handlers are matched by the exact type. `AppDestination` and `SettingsDestination` need two
  handlers, even if both are enums in the same file.
- **Event handlers can only open destinations.** The handler receives `any Navigation`, which has
  `global(destination:style:)` only. Add a destination case for anything an event needs to open.

## Debugging an "Unhandled" assertion

1. Read the type name in the message (`Unhandled navigation request for …` / `Unhandled component event …`).
2. Find where the request is made: on the root stack, in a pushed screen, inside a sheet, or inside a popup.
3. Using the table above, check that a handler for that exact type is attached at a place that serves it.
4. Fix it by moving the handler up (above the root stack) or adding one to the stack that makes the request.
