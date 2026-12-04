import SwiftUI


/// All presentation actions of one ``CoordinationStack``, grouped together.
///
/// Get it from ``NavigationProxy/coordinator``, for example in a closure
/// that receives a ``NavigationProxy`` instead of reading each environment value:
///
/// ```swift
/// CoordinationStack { navigate in
///     Button("Settings") {
///         navigate.coordinator.sheet { SettingsView() }
///     }
/// }
/// ```
public struct CoordinatorProxy: Sendable {
    /// Pushes a view onto the stack. Same as the `\.push` environment value.
    public let push: PushProxy
    /// Pops views from the stack. Same as the `\.pop` environment value.
    public let pop: PopProxy
    /// Presents a sheet. Same as the `\.sheet` environment value.
    public let sheet: SheetProxy
    /// Presents a full-screen sheet. Same as the `\.fullScreenSheet` environment value.
    public let fullScreenSheet: SheetProxy
    /// Shows a popup. Same as the `\.popup` environment value.
    public let popup: PopupProxy
    /// Dismisses the sheet that hosts the stack. Same as the `\.dismissRoot` environment value.
    public let dismissRoot: DismissRootProxy
}

extension CoordinatorProxy {
    static let unsupported = CoordinatorProxy(
        push: .unsupported,
        pop: .unsupported,
        sheet: .unsupported,
        fullScreenSheet: .unsupported,
        popup: .unsupported,
        dismissRoot: .unsupported
    )
}
