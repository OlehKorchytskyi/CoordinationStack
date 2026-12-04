import SwiftUI


/// Presents or dismisses a sheet from the current ``CoordinationStack``.
///
/// Used for both the `\.sheet` and `\.fullScreenSheet` environment values.
///
/// ```swift
/// @Environment(\.sheet) private var sheet
///
/// Button("New") {
///     sheet { NewItemView() }
/// }
/// ```
///
/// Each stack shows one sheet at a time: presenting a new one replaces the current one.
/// The sheet's content starts with an empty coordination context, so wrap it in its own
/// ``CoordinationStack`` to push screens inside it.
public struct SheetProxy: Sendable {
    /// `false` when the proxy is used outside a ``CoordinationStack``.
    public private(set) var supported: Bool = true
    /// The underlying action. Pass `nil` to dismiss. Prefer calling the proxy as a function.
    public let sheet: @MainActor @Sendable (Destination?) -> Void

    @MainActor
    private func callAsFunction<ID: Hashable, Destination: View>(id: ID, @ViewBuilder destination: @escaping @MainActor () -> Destination) {
        guard supported else {
            assertionFailure("⚠️ Using SheetProxy outside of the CoordinationStack")
            return
        }
        
        let destination = SheetProxy.Destination(id: id) {
            AnyView(destination())
        }
        
        sheet(destination)
    }
    
    /// Presents the view as a sheet.
    /// - Parameter destination: A view builder that creates the sheet's content.
    @MainActor
    public func callAsFunction<Destination: View>(@ViewBuilder _ destination: @escaping @MainActor () -> Destination) {
        self(id: UUID(), destination: { destination() })
    }

    /// Dismisses the sheet presented by this proxy.
    @MainActor
    public func dismiss() {
        guard supported else {
            assertionFailure("⚠️ Using SheetProxy outside of the CoordinationStack")
            return
        }
        
        sheet(nil)
    }
}

extension SheetProxy {
    /// A presented sheet.
    public struct Destination: Identifiable {
        /// A unique identifier of this presentation.
        public let id: AnyHashable
        /// Creates the sheet's content.
        @ViewBuilder public let root: @MainActor () -> AnyView
    }
}

extension SheetProxy {
    static let unsupported = SheetProxy(supported: false, sheet: { _ in })
}

public extension EnvironmentValues {
    /// Presents a view as a sheet from the current ``CoordinationStack``.
    @Entry var sheet: SheetProxy = .unsupported
}



