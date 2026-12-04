import SwiftUI


/// Dismisses the view that hosts the current ``CoordinationStack``, usually a sheet or full-screen sheet.
///
/// Unlike SwiftUI's `dismiss`, which pops a pushed screen, `dismissRoot` closes the whole
/// presentation, no matter how many screens were pushed inside it.
///
/// ```swift
/// struct LastStep: View {
///     @Environment(\.dismissRoot) private var dismissRoot
///
///     var body: some View {
///         Button("Done") { dismissRoot() }
///     }
/// }
/// ```
public struct DismissRootProxy: Sendable {
    /// `false` when the proxy is used outside a ``CoordinationStack``.
    public internal(set) var supported: Bool = true
    /// The underlying dismiss action. Prefer calling the proxy as a function.
    public let dismiss: @MainActor @Sendable () -> Void

    /// Dismisses the view that hosts the current stack.
    @MainActor
    public func callAsFunction() {
        guard supported else {
            assertionFailure("⚠️ Using DismissRootProxy outside of the CoordinationStack")
            return
        }
        dismiss()
    }
}

extension DismissRootProxy {
    static let unsupported = DismissRootProxy(
        supported: false,
        dismiss: { }
    )
}

public extension EnvironmentValues {
    /// Dismisses the sheet or full-screen sheet that hosts the current ``CoordinationStack``.
    @Entry var dismissRoot: DismissRootProxy = .unsupported
}
