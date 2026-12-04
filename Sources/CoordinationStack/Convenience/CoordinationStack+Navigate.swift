import SwiftUI

extension CoordinationStack {
    /// Creates a stack whose root view builder receives the stack's ``NavigationProxy``.
    ///
    /// Handy for small screens that don't need their own view type:
    ///
    /// ```swift
    /// CoordinationStack { navigate in
    ///     Button("Close") { navigate.dismissRoot() }
    /// }
    /// ```
    ///
    /// - Parameter content: A view builder that receives the navigation proxy and creates the root view.
    @_disfavoredOverload
    public init<Content: View>(@ViewBuilder _ content: @escaping (NavigationProxy) -> Content) where Root == _ExposedNavigationProxyView<Content> {
        self.init {
            _ExposedNavigationProxyView(content: content)
        }
    }
}

/// Implementation detail of ``CoordinationStack/init(_:)-((NavigationProxy)->Content)``. Don't use it directly.
public struct _ExposedNavigationProxyView<Content: View>: View {
    
    let content: (NavigationProxy) -> Content
    
    @Environment(\.navigate) var navigate
    
    public var body: some View {
        content(navigate)
    }
}
