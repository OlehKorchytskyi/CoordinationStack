import SwiftUI


/// Pushes a view onto the current ``CoordinationStack``.
///
/// Pass the view itself: no `navigationDestination` or `Hashable` value is needed.
///
/// ```swift
/// @Environment(\.push) private var push
///
/// Button("Edit") {
///     push { EditView(item: item) }
/// }
/// ```
public struct PushProxy: @unchecked Sendable {

    /// `false` when the proxy is used outside a ``CoordinationStack``.
    public private(set) var supported: Bool = true
    /// The navigation path of the stack.
    public var path: Binding<NavigationPath>
    
    @MainActor
    private func callAsFunction<ID: Hashable, Destination: View>(id: ID, @ViewBuilder destination: @escaping () -> Destination) {
        guard supported else {
            assertionFailure("⚠️ Using PushProxy outside of the CoordinationStack")
            return
        }
                
        let destination = PushProxy.Destination(id: id, root: { AnyView(destination()) })
        
        path.wrappedValue.append(destination)
    }
    
    /// Pushes the view onto the stack.
    /// - Parameter destination: A view builder that creates the view to push.
    @MainActor
    public func callAsFunction<Destination: View>(@ViewBuilder _ destination: @escaping () -> Destination) {
        callAsFunction(id: UUID(), destination: destination)
    }
}

extension PushProxy {
    /// A pushed view, stored in the stack's navigation path.
    public struct Destination: Identifiable, Hashable {

        /// A unique identifier of this push.
        public let id: AnyHashable
        let root: () -> AnyView
        
        public static func == (lhs: PushProxy.Destination, rhs: PushProxy.Destination) -> Bool {
            lhs.id == rhs.id
        }
        
        public func hash(into hasher: inout Hasher) {
            hasher.combine(id)
        }
    }
}

extension PushProxy {
    static let unsupported = PushProxy(supported: false, path: .constant(NavigationPath()))
}

public extension EnvironmentValues {
    /// Pushes views onto the current ``CoordinationStack``.
    @Entry var push: PushProxy = .unsupported
}

