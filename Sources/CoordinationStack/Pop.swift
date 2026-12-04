import SwiftUI


/// Removes pushed views from the current ``CoordinationStack``.
///
/// ```swift
/// @Environment(\.pop) private var pop
///
/// pop()         // back one screen
/// pop.toRoot()  // back to the root view
/// ```
public struct PopProxy: @unchecked Sendable {
    /// `false` when the proxy is used outside a ``CoordinationStack``.
    public private(set) var supported: Bool = true
    /// The navigation path of the stack.
    public var path: Binding<NavigationPath>

    /// Pops the top view, or every pushed view.
    /// - Parameter toRoot: Pass `true` to go back to the root view. Defaults to `false`.
    @MainActor
    public func callAsFunction(toRoot: Bool = false) {
        guard supported else {
            assertionFailure("⚠️ Using PopProxy outside of the CoordinationStack")
            return
        }
        
        while path.wrappedValue.count >= 1 {
            path.wrappedValue.removeLast()
            if toRoot == false { break }
        }
    }
    
    /// Pops every pushed view and goes back to the root view.
    @MainActor public func toRoot() {
        self(toRoot: true)
    }
}

extension PopProxy {
    static let unsupported = PopProxy(supported: false, path: .constant(NavigationPath()))
}

public extension EnvironmentValues {
    /// Pops views from the current ``CoordinationStack``.
    @Entry var pop: PopProxy = .unsupported
}
