import SwiftUI

/**
 A container view that manages navigation and presentation for its content:
 push, pop, sheets, full-screen sheets and popups.

 Use `CoordinationStack` in place of `NavigationStack`. Views inside it read
 navigation actions from the environment and call them directly, so no path,
 `@State` flag or `.sheet(isPresented:)` modifier is needed in the view that presents.

 ```swift
 CoordinationStack {
     ContentView()
 }
 ```

 ```swift
 struct ContentView: View {
     @Environment(\.push) private var push
     @Environment(\.pop) private var pop
     @Environment(\.sheet) private var sheet
     @Environment(\.fullScreenSheet) private var fullScreenSheet
     @Environment(\.popup) private var popup
     @Environment(\.dismissRoot) private var dismissRoot
     @Environment(\.navigate) private var navigate

     var body: some View {
         VStack {
             Button("Push Detail") {
                 push { DetailView() }
             }
             Button("Show Sheet") {
                 sheet { ModalView() }
             }
             Button("Show Popup") {
                 popup { container in
                     PopupContent()
                 }
             }
         }
     }
 }
 ```

 ### Available environment values

 | Key | Type | What it does |
 |---|---|---|
 | `\.push` | ``PushProxy`` | Pushes a view onto the stack. |
 | `\.pop` | ``PopProxy`` | Goes back one screen, or to the root. |
 | `\.sheet` | ``SheetProxy`` | Presents or dismisses a sheet. |
 | `\.fullScreenSheet` | ``SheetProxy`` | Presents or dismisses a full-screen sheet. |
 | `\.popup` | ``PopupProxy`` | Shows or dismisses a popup over the whole stack. |
 | `\.dismissRoot` | ``DismissRootProxy`` | Dismisses the sheet that hosts this stack. |
 | `\.navigate` | ``NavigationProxy`` | Global destinations, component events and all of the above. |

 ### Nesting

 A `CoordinationStack` placed inside another one (without a sheet in between)
 does nothing on its own: its content joins the outer stack.

 Sheets, full-screen sheets and popups start with an empty coordination context.
 To push screens inside a sheet, wrap the sheet's content in its own `CoordinationStack`.
 ``DismissRootProxy`` from inside it closes the whole sheet.

 ```swift
 sheet {
     CoordinationStack {
         StepOne()
     }
 }
 ```

 ### Presentation rules

 - One sheet and one full-screen sheet per stack at a time. Presenting a new one replaces the current one.
 - One popup per stack at a time. Presenting a new popup dismisses the current one first,
   including its closing animation if it uses ``PopupContentPresenter``.
 - Calling an action outside a `CoordinationStack` does nothing and triggers an assertion in debug builds.
 */
public struct CoordinationStack<Root: View>: View {

    private let root: Root

    /// Creates a stack with the given root view.
    /// - Parameter root: A view builder that creates the root view of the stack.
    public init(@ViewBuilder _ root: () -> Root) {
        self.root = root()
    }
    
    @Environment(\.currentCoordinator) private var currentCoordinator
    
    /// The view content, showing either the coordinated stack with navigation and presentation proxies
    /// or the root content when already within a coordination context.
    public var body: some View {
        if let _ = currentCoordinator {
            root
        } else {
            coordinatedStack
                // Popups support
                .overlay(alignment: .top) {
                    popups
                }
        }
    }
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var sheetItem: SheetProxy.Destination? = nil
    @State private var fullScreenSheetItem: SheetProxy.Destination? = nil
    
    private var coordinatedStack: some View {
        let coordinator = CoordinatorProxy(
            push: pushProxy,
            pop: popProxy,
            sheet: sheetProxy,
            fullScreenSheet: fullScreenCoverProxy,
            popup: popupProxy,
            dismissRoot: dismissRootProxy
        )
        
        return navigationStack
            .coordinationContext(for: coordinator, navigation: navigationProxy)
            // Sheet navigation support
            .sheet(item: $sheetItem) { item in
                item.root()
                    // Breaking presenter's coordination context
                    .clearCoordinationContext()
                    // This helps to fix sheet appearance with correct detents,
                    // and also fixes preferences propagation
                    .id(item.id)
            }
            .fullScreenCover(item: $fullScreenSheetItem) { item in
                item.root()
                    // Breaking presenter's coordination context
                    .clearCoordinationContext()
                    // This helps to fix sheet appearance with correct detents,
                    // and also fixes preferences propagation
                    .id(item.id)
            }
    }
    
    private var dismissRootProxy: DismissRootProxy {
        DismissRootProxy { [dismiss] in dismiss() }
    }
    
    // MARK: Navigation Stack
    
    @State private var path = NavigationPath()
    
    private var navigationStack: some View {
        NavigationStack(path: $path) {
            root
                .navigationDestination(for: PushProxy.Destination.self) { destination in
                    destination.root()
                }
        }
        .preference(key: CoordinationStackPathCountKey.self, value: path.count)
        .onPreferenceChange(NestedNavigationHandlerRegistryKey.self) { [$nestedNavigationHandlerRegistry] registry in
            // Capturing state binding, for handling preference change, is the suggested approach by Apple engineers:
            // https://stackoverflow.com/a/79273163
            $nestedNavigationHandlerRegistry.wrappedValue = registry
        }
        .transformPreference(NestedNavigationHandlerRegistryKey.self) {
            // Clearing nested navigation handler registry, since we handled it
            $0 = .unhandled
        }
        .onPreferenceChange(NestedComponentEventHandlerRegistryKey.self) { [$nestedComponentEventHandlerRegistry] registry in
            // Capturing state binding, for handling preference change, is the suggested approach by Apple engineers:
            // https://stackoverflow.com/a/79273163
            $nestedComponentEventHandlerRegistry.wrappedValue = registry
        }
        .transformPreference(NestedComponentEventHandlerRegistryKey.self) {
            // Clearing nested navigation handler registry, since we handled it
            $0 = .unhandled
        }
    }
    
    @State private var nestedNavigationHandlerRegistry: NavigationHandlerRegistry = .unhandled
    @State private var nestedComponentEventHandlerRegistry: ComponentEventHandlerRegistry = .unhandled
    
    @Environment(\.navigationHandlerRegistry) private var navigationHandlerRegistry
    @Environment(\.componentEventHandlerRegistry) private var componentEventHandlerRegistry
    
    private var navigationProxy: NavigationProxy {
        let coordinator = CoordinatorProxy(
            push: pushProxy,
            pop: popProxy,
            sheet: sheetProxy,
            fullScreenSheet: fullScreenCoverProxy,
            popup: popupProxy,
            dismissRoot: dismissRootProxy
        )
        
        return NavigationProxy(
            coordinator: coordinator,
            navigate: navigateProxy,
            emitEvent: emitNavigationEventProxy
        )
    }
    
    private var navigateProxy: NavigateProxy {
        let coordinator = CoordinatorProxy(
            push: pushProxy,
            pop: popProxy,
            sheet: sheetProxy,
            fullScreenSheet: fullScreenCoverProxy,
            popup: popupProxy,
            dismissRoot: dismissRootProxy
        )
        
        return NavigateProxy { [navigationHandlerRegistry, nestedNavigationHandlerRegistry, coordinator] destination, style in
            let presenter = NavigationPresenter(style: style, coordinator: coordinator)
            
            if navigationHandlerRegistry.canNavigate(destination, using: presenter) {
                // Handling navigation using handler from outside (above) CoordinationStack
                navigationHandlerRegistry.navigate(destination, using: presenter)
            } else if nestedNavigationHandlerRegistry.canNavigate(destination, using: presenter) {
                // Handling navigation using nested handler from CoordinationStack stack
                nestedNavigationHandlerRegistry.navigate(destination, using: presenter)
            } else {
                assertionFailure("""
                ⚠️ Unhandled navigation request for \(String(describing: destination)). Use view modifier to handle global navigation: 
                <view>.navigateGlobalDestination(for: \(String(describing: type(of: destination))).self) { destination, presenter in
                    switch destination {
                        
                    }
                }
                
                """)
            }
        }
    }
    
    private var emitNavigationEventProxy: EmitNavigationEventProxy {
        EmitNavigationEventProxy { [componentEventHandlerRegistry, nestedComponentEventHandlerRegistry, navigateProxy] event in
            if componentEventHandlerRegistry.canHandleEvent(event) {
                // Handling event using handler from outside (above) CoordinationStack
                componentEventHandlerRegistry.handleEvent(event, using: navigateProxy)
            } else if nestedComponentEventHandlerRegistry.canHandleEvent(event) {
                // Handling event using nested handler from CoordinationStack stack
                nestedComponentEventHandlerRegistry.handleEvent(event, using: navigateProxy)
            } else {
                assertionFailure("""
                ⚠️ Unhandled component event \(String(describing: event)). Use view modifier to navigation events:
                <view>.handleComponentEvent(for: \(String(describing: type(of: event))).self) { event, navigate in
                    switch event {
                        
                    }
                }
                
                """)
            }
        }
    }
    
    private var sheetProxy: SheetProxy {
        SheetProxy(sheet: { [$sheetItem] in $sheetItem.wrappedValue = $0 })
    }
    
    private var fullScreenCoverProxy: SheetProxy {
        SheetProxy(sheet: { [$fullScreenSheetItem] in $fullScreenSheetItem.wrappedValue = $0 })
    }
    
    private var pushProxy: PushProxy {
        PushProxy(path: $path)
    }
    
    private var popProxy: PopProxy {
        PopProxy(path: $path)
    }
    
    // MARK: Popups
    @State private var popup: PopupProxy.Popup?
    @State private var dismissPopup: PopupDismissalOverride = .notOverridden
    
    private var popupProxy: PopupProxy {
        PopupProxy { [$popup,$dismissPopup] newPopup in
            // Checking if there is already presented popup
            if let _ = $popup.wrappedValue {
                // Calling overwritten dismissal for currently presented popup
                $dismissPopup.wrappedValue.perform { [$popup] in
                    // Dismissing current
                    $popup.wrappedValue = nil
                    // presenting new one
                    $popup.wrappedValue = newPopup
                }
            } else {
                $popup.wrappedValue = newPopup
            }
        } dismissPopup: { [$popup,$dismissPopup] completion in
            // Calling overwritten dismissal
            $dismissPopup.wrappedValue.perform { [$popup] in
                // Dismissing popup
                $popup.wrappedValue = nil
                completion?()
            }
        }
    }
    
    private var popups: some View {
        GeometryReader { container in
            if let popup {
                popup.body(container)
                    // Giving popup view just popup proxy
                    .environment(\.popup, popupProxy)
            }
        }
        // Performing task for current popup
        .task(id: popup?.id) {
            await popup?.task?()
        }
        // Breaking presenter's coordination context
        .clearCoordinationContext()
        // Supporting popup custom dismissal behavior
        .onPreferenceChange(PopupDismissalOverrideKey.self) { [$dismissPopup] popupDismissal in
            // Capturing state binding, for handling preference change, is the suggested approach by Apple engineers:
            // https://stackoverflow.com/a/79273163
            
            // Capturing overriten popup dismissal
            $dismissPopup.wrappedValue = popupDismissal
        }
        .transformPreference(PopupDismissalOverrideKey.self) { popupDismissal in
            // Clearing overwritten popup dismissal, since we handled it
            popupDismissal = .notOverridden
        }
    }
}

extension EnvironmentValues {
    @Entry var currentCoordinator: CoordinatorProxy?
}


// MARK: - Helpers

private struct _WithCoordinationContext: ViewModifier {
    
    let coordinator: CoordinatorProxy
    let navigation: NavigationProxy
    
    func body(content: Content) -> some View {
        content
            .environment(\.fullScreenSheet, coordinator.fullScreenSheet)
            .environment(\.sheet, coordinator.sheet)
            .environment(\.popup, coordinator.popup)
            .environment(\.push, coordinator.push)
            .environment(\.pop, coordinator.pop)
            .environment(\.dismissRoot, coordinator.dismissRoot)
            .environment(\.navigate, navigation)
            .environment(\.currentCoordinator, coordinator)
    }
}

private struct _WithoutCoordinationContext: ViewModifier {
    func body(content: Content) -> some View {
        content
            .environment(\.fullScreenSheet, .unsupported)
            .environment(\.sheet, .unsupported)
            .environment(\.popup, .unsupported)
            .environment(\.push, .unsupported)
            .environment(\.pop, .unsupported)
            .environment(\.dismissRoot, .unsupported)
            .environment(\.navigate, .unsupported)
            .environment(\.currentCoordinator, nil)
    }
}

private extension View {
    func coordinationContext(for coordinator: CoordinatorProxy, navigation: NavigationProxy) -> some View {
        modifier(_WithCoordinationContext(coordinator: coordinator, navigation: navigation))
    }
    
    func clearCoordinationContext() -> some View {
        modifier(_WithoutCoordinationContext())
    }
}

struct CoordinationStackPathCountKey: PreferenceKey {
    static let defaultValue: Int? = nil
    
    static func reduce(value: inout Int?, nextValue: () -> Int?) {
        if let next = nextValue() {
            value = next
        }
    }
}
