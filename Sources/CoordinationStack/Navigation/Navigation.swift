import SwiftUI


/// A screen that views can open by value, without knowing which view implements it.
///
/// Describe your app's screens as a type, usually an enum:
///
/// ```swift
/// enum AppDestination: GlobalDestination {
///     case profile(User.ID)
///     case settings
/// }
/// ```
///
/// Register how to build them with ``/CoordinationStack/SwiftUICore/View/navigateGlobalDestination(for:_:)``,
/// then open them from any view in the stack with ``Navigation/global(destination:style:)``.
public protocol GlobalDestination { }

/// Something that happened in a reusable view, reported to the screen that owns it.
///
/// ```swift
/// enum RowEvent: ComponentEvent {
///     case selected(Item.ID)
/// }
/// ```
///
/// Emit events with ``EmitsNavigationEvent/after(event:)`` and handle them with
/// ``/CoordinationStack/SwiftUICore/View/handleComponentEvent(for:_:)``.
public protocol ComponentEvent { }

/// A type that can open global destinations.
public protocol Navigation {
    /// Opens a global destination.
    ///
    /// ```swift
    /// navigate.global(destination: AppDestination.settings, style: .sheet)
    /// ```
    ///
    /// - Parameters:
    ///   - destination: The destination to open. Its type must be registered with
    ///     ``/CoordinationStack/SwiftUICore/View/navigateGlobalDestination(for:_:)``.
    ///   - style: How to present it: push, sheet or full-screen sheet.
    @MainActor func global(destination: some GlobalDestination, style: NavigationPresenter.Style)
}

/// A type that can report component events.
public protocol EmitsNavigationEvent {
    /// Reports a component event to the handler registered with ``/CoordinationStack/SwiftUICore/View/handleComponentEvent(for:_:)``.
    ///
    /// ```swift
    /// navigate.after(event: RowEvent.selected(item.id))
    /// ```
    @MainActor func after(event componentEvent: some ComponentEvent)
}

protocol NavigationExtra {
    @MainActor func pop(toRoot: Bool)
    @MainActor func dismissRoot()
}

/// The navigator of the current ``CoordinationStack``.
///
/// Read it from the environment, or get it from ``CoordinationStack/init(_:)-((NavigationProxy)->Content)``:
///
/// ```swift
/// @Environment(\.navigate) private var navigate
///
/// navigate.global(destination: AppDestination.profile(id), style: .push)
/// navigate.after(event: RowEvent.selected(id))
/// navigate.pop(toRoot: true)
/// navigate.dismissRoot()
/// navigate.coordinator.popup { _ in Toast() }
/// ```
public struct NavigationProxy: Sendable, Navigation, EmitsNavigationEvent, NavigationExtra {

    /// The stack's presentation actions: push, pop, sheet, full-screen sheet, popup and dismiss root.
    public let coordinator: CoordinatorProxy
    let navigate: NavigateProxy
    let emitEvent: EmitNavigationEventProxy
    
    
    // MARK: Navigation
    @MainActor
    public func global(destination: some GlobalDestination, style: NavigationPresenter.Style) {
        navigate.global(destination: destination, style: style)
    }
    
    // MARK: EmitNavigationEvent
    @MainActor
    public func after(event componentEvent: some ComponentEvent) {
        emitEvent.after(event: componentEvent)
    }
    
    // MARK: NavigationExtra
    /// Pops the top view, or every pushed view.
    /// - Parameter toRoot: Pass `true` to go back to the root view. Defaults to `false`.
    @MainActor
    public func pop(toRoot: Bool = false) {
        coordinator.pop(toRoot: toRoot)
    }

    /// Dismisses the sheet or full-screen sheet that hosts the stack.
    @MainActor
    public func dismissRoot() {
        coordinator.dismissRoot()
    }
}

/// Opens global destinations. Passed to ``/CoordinationStack/SwiftUICore/View/handleComponentEvent(for:_:)`` handlers.
public struct NavigateProxy: Sendable, Navigation {
    
    let globalDestination: @MainActor @Sendable (GlobalDestination, NavigationPresenter.Style) -> Void
    
    @MainActor
    public func global(destination: some GlobalDestination, style: NavigationPresenter.Style) {
        self.globalDestination(destination, style)
    }
}

/// Reports component events to their handlers.
public struct EmitNavigationEventProxy: Sendable, EmitsNavigationEvent {
    
    let componentEvent: @MainActor @Sendable (ComponentEvent) -> Void
    
    @MainActor
    public func after(event componentEvent: some ComponentEvent) {
        self.componentEvent(componentEvent)
    }
}

/// Shows a view in the style the caller of ``Navigation/global(destination:style:)`` asked for.
///
/// Passed to ``/CoordinationStack/SwiftUICore/View/navigateGlobalDestination(for:_:)`` handlers. Call it as a function:
///
/// ```swift
/// .navigateGlobalDestination(for: AppDestination.self) { destination, present in
///     switch destination {
///     case .settings: present { SettingsView() }
///     }
/// }
/// ```
public struct NavigationPresenter: Sendable {

    /// How a global destination is presented.
    public enum Style: Sendable {
        /// Pushes the view onto the stack.
        case push
        /// Presents the view as a sheet.
        case sheet
        /// Presents the view as a full-screen sheet.
        case fullScreenSheet
    }

    let style: Style
    let coordinator: CoordinatorProxy

    /// Shows the view in the requested style.
    /// - Parameter destination: A view builder that creates the view.
    @MainActor
    public func present<Destination: View>(@ViewBuilder _ destination: @escaping @MainActor () -> Destination) {
        switch style {
        case .push:
            coordinator.push(destination)
        case .sheet:
            coordinator.sheet(destination)
        case .fullScreenSheet:
            coordinator.fullScreenSheet(destination)
        }
    }
    
    /// Shows the view in the requested style. Same as ``present(_:)``.
    /// - Parameter destination: A view builder that creates the view.
    @MainActor
    public func callAsFunction<Destination: View>(@ViewBuilder _ destination: @escaping @MainActor () -> Destination) {
        present(destination)
    }
}

extension NavigateProxy {
    static let unsupported = NavigateProxy { destination, _ in
        assertionFailure("⚠️ Using NavigateProxy, to navigate \(String(describing: destination)) global destination, outside of the CoordinationStack.")
    }
}

extension EmitNavigationEventProxy {
    static let unsupported = EmitNavigationEventProxy { event in
        assertionFailure("⚠️ Using EmitNavigationEventProxy, to report component event \(String(describing: event)), outside of the CoordinationStack.")
    }
}

extension NavigationProxy {
    /// A proxy that does nothing. It is the environment's value outside a ``CoordinationStack``.
    public static let unsupported = NavigationProxy(
        coordinator: .unsupported,
        navigate: .unsupported,
        emitEvent: .unsupported
    )
}

public extension EnvironmentValues {
    /// The navigator of the current ``CoordinationStack``.
    @Entry var navigate: NavigationProxy = .unsupported
}
