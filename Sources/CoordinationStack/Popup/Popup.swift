import SwiftUI

/// Shows or dismisses a popup over the whole ``CoordinationStack``.
///
/// A popup is any view drawn in an overlay above the stack, including the navigation bar:
/// dialogs, toasts, menus. The view builder receives a `GeometryProxy` of the overlay.
///
/// ```swift
/// @Environment(\.popup) private var popup
///
/// popup { container in
///     Toast(text: "Saved")
/// } task: {
///     try? await Task.sleep(for: .seconds(2))
///     popup.dismiss(nil)
/// }
/// ```
///
/// Wrap the popup's content in ``PopupContentPresenter`` to get a dimmed background
/// and animated presentation and dismissal.
///
/// Each stack shows one popup at a time: presenting a new one dismisses the current one first.
/// The popup's content starts with an empty coordination context, except for `\.popup` itself.
public struct PopupProxy: Sendable {
    /// `false` when the proxy is used outside a ``CoordinationStack``.
    public let supported: Bool

    /// The underlying action. Prefer calling the proxy as a function.
    public let popup: @MainActor @Sendable (Popup) -> Void

    /// A closure called after the popup is dismissed.
    public typealias DismissCallback = @MainActor () -> Void
    private let dismissPopup: @MainActor @Sendable (DismissCallback?) -> Void
    
    fileprivate init(
        supported: Bool,
        popup: @escaping @MainActor @Sendable (Popup) -> Void,
        dismissPopup: @escaping @MainActor @Sendable (DismissCallback?) -> Void
    ) {
        self.supported = supported
        self.popup = popup
        self.dismissPopup = dismissPopup
    }
    
    init(
        popup: @escaping @MainActor @Sendable (Popup) -> Void,
        dismissPopup: @escaping @MainActor @Sendable (DismissCallback?) -> Void
    ) {
        self.supported = true
        self.popup = popup
        self.dismissPopup = dismissPopup
    }

    
    @MainActor
    private func callAsFunction<ID: Hashable, Popup: View>(
        id: ID,
        @ViewBuilder body: @escaping @MainActor (GeometryProxy) -> Popup,
        task: (@MainActor @Sendable () async -> Void)? = nil
    ) {
        guard supported else {
            assertionFailure("⚠️ Using PopupProxy outside of the CoordinationStack")
            return
        }
        
        let opaqueTask: (@MainActor @Sendable () async -> Void)? = if let task {
            { await task() }
        } else {
            nil
        }
        
        popup(PopupProxy.Popup(id: id, task: opaqueTask) {
            AnyView(body($0))
        })
    }
    
    /// Shows a popup over the stack.
    /// - Parameters:
    ///   - body: A view builder that receives the overlay's geometry and creates the popup.
    ///   - task: An optional async task that starts when the popup appears and is cancelled
    ///     when it goes away. Use it, for example, to dismiss a toast after a delay.
    @MainActor
    public func callAsFunction<Popup: View>(
        @ViewBuilder _ body: @escaping @MainActor (GeometryProxy) -> Popup,
        task: (@MainActor @Sendable () async -> Void)? = nil
    ) {
        let opaqueTask: (@MainActor @Sendable () async -> Void)? = if let task {
            { await task() }
        } else {
            nil
        }
        
        callAsFunction(id: UUID(), body: { body($0) }, task: opaqueTask)
    }
    
    /// Dismisses the current popup.
    ///
    /// If the popup uses ``PopupContentPresenter``, its closing animation plays first.
    /// - Parameter completion: Called after the popup is removed, or `nil`.
    @MainActor public func dismiss(_ completion: DismissCallback?) {
        guard supported else {
            assertionFailure("⚠️ Using PopupProxy outside of the CoordinationStack")
            return
        }
        
        dismissPopup(completion)
    }
}

extension PopupProxy {
    /// A presented popup.
    public struct Popup: Identifiable {
        /// A unique identifier of this presentation.
        public let id: AnyHashable
        /// The task that runs while the popup is shown.
        public let task: (@MainActor @Sendable () async -> Void)?
        /// Creates the popup's content from the overlay's geometry.
        @ViewBuilder public let body: @MainActor (GeometryProxy) -> AnyView
    }
}

extension PopupProxy {
    static let unsupported = PopupProxy(
        supported: false,
        popup: { _ in },
        dismissPopup: { _ in }
    )
}

public extension EnvironmentValues {
    /// Shows popups over the current ``CoordinationStack``.
    @Entry var popup: PopupProxy = .unsupported
}
