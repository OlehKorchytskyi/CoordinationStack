import SwiftUI


/// Presents popup content with an optional dimmed background and animated appearance and dismissal.
///
/// Use it as the root of a view shown with ``PopupProxy``. Add a `.transition` to the content
/// to choose how it appears and goes away.
///
/// ```swift
/// struct ConfirmDialog: View {
///     let onConfirm: () -> Void
///
///     var body: some View {
///         PopupContentPresenter(dimmed: true, backgroundTapCancels: true) { presenter in
///             VStack {
///                 Text("Delete this item?")
///                 Button("Cancel") { presenter.cancel() }
///                 Button("Delete", role: .destructive) {
///                     presenter.dismiss { onConfirm() }
///                 }
///             }
///             .padding()
///             .background(.background, in: RoundedRectangle(cornerRadius: 16))
///             .frame(maxWidth: .infinity, maxHeight: .infinity)
///             .transition(.scale.combined(with: .opacity))
///         }
///     }
/// }
///
/// popup { _ in ConfirmDialog { delete() } }
/// ```
///
/// The presenter takes over ``PopupProxy/dismiss(_:)``: any dismissal, including showing
/// another popup, plays the closing animation before the popup is removed.
public struct PopupContentPresenter<Content: View>: View {

    /// Whether a dimmed background is drawn behind the content.
    public let dimmed: Bool
    /// Whether tapping the dimmed background cancels the popup.
    public let backgroundTapCancels: Bool

    /// Creates the content from the presenter's proxy.
    @ViewBuilder
    public let content: (PopupContentPresenterProxy) -> Content

    /// Called inside the presentation animation.
    public let animatingPresentation: (@MainActor () -> Void)?
    /// Called inside the dismissal animation.
    public let animatingDismissal: (@MainActor () -> Void)?

    /// Called after the popup is removed, when it was cancelled.
    public let onCancel: (@MainActor () -> Void)?
    /// Called after the popup is removed, whether it was dismissed or cancelled.
    public let onDismiss: (@MainActor () -> Void)?

    /// Creates a popup presenter.
    /// - Parameters:
    ///   - dimmed: Draws a dimmed background behind the content.
    ///   - backgroundTapCancels: Cancels the popup when the dimmed background is tapped. Defaults to `false`.
    ///   - content: A view builder that receives a ``PopupContentPresenterProxy`` and creates the content.
    ///   - animatingPresentation: Called inside the presentation animation, to animate your own state.
    ///   - animatingDismissal: Called inside the dismissal animation, to animate your own state.
    ///   - onCancel: Called after the popup is removed, when it was cancelled.
    ///   - onDismiss: Called after the popup is removed, whether it was dismissed or cancelled.
    public init(
        dimmed: Bool,
        backgroundTapCancels: Bool = false,
        @ViewBuilder _ content: @escaping (PopupContentPresenterProxy) -> Content,
        animatingPresentation: (@MainActor () -> Void)? = nil,
        animatingDismissal: (@MainActor () -> Void)? = nil,
        onCancel: (@MainActor () -> Void)? = nil,
        onDismiss: (@MainActor () -> Void)? = nil
    ) {
        self.dimmed = dimmed
        self.backgroundTapCancels = backgroundTapCancels
        self.content = content
        self.animatingPresentation = animatingPresentation
        self.animatingDismissal = animatingDismissal
        self.onCancel = onCancel
        self.onDismiss = onDismiss
    }
    
    @State private var postDismissalAction: (@MainActor () -> Void)? = nil
    
    @Environment(\.popup) private var popup
    
    @State private var isContentPresented = false
    @State private var isCanceled = false
    
    public var body: some View {
        GeometryReader { container in
            if dimmed {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .contentShape(.rect)
                    .onTapGesture {
                        if backgroundTapCancels {
                            cancel(nil)
                        }
                    }
            }
            
            if isContentPresented {
                content(proxy(for: container))
                    // Inserting presenter proxy to add support
                    // for child views to dismiss popup on its own
                    .environment(\.popupPresenter, proxy(for: container))
            }
        }
        .onAppear {
            withAnimation(presentAnimation) {
                isContentPresented = true
                animatingPresentation?()
            }
        }
        .preference(key: PopupDismissalOverrideKey.self, value: .overridden { dismiss in
            if #available(iOS 17.0, *) {
                withAnimation(dismissAnimation, completionCriteria: .logicallyComplete) {
                    isContentPresented = false
                    animatingDismissal?()
                } completion: {
                    dismiss()
                    if isCanceled {
                        onCancel?()
                    }
                    onDismiss?()
                    postDismissalAction?()
                }
            } else {
                withAnimation(dismissAnimation) {
                    isContentPresented = false
                    animatingDismissal?()
                }
                
                Task {
                    do {
                        try await Task.sleep(for: .seconds(0.5))
                        dismiss()
                        if isCanceled {
                            onCancel?()
                        }
                        onDismiss?()
                        postDismissalAction?()
                    } catch is CancellationError {
                        // Canceled
                    } catch {
                        // Skip dismissal and its callbacks if the delay is interrupted.
                        print("⚠️ CoordinationStack: Popup dismissal delay was interrupted. Dismissal and its callbacks were skipped. Error: \(error)")
                    }
                }
            }
        })
    }

    private func proxy(for container: GeometryProxy) -> PopupContentPresenterProxy {
        PopupContentPresenterProxy(container: container) { postAction in
            cancel(postAction)
        } dismissAction: { postAction in
            dismiss(postAction)
        }

    }
    
    private func cancel(_ postAction: PopupContentPresenterProxy.PostDismissAction?) {
        isCanceled = true
        postDismissalAction = postAction
        popup.dismiss(nil)
    }
    
    private func dismiss(_ postAction: PopupContentPresenterProxy.PostDismissAction?) {
        isCanceled = false
        postDismissalAction = postAction
        popup.dismiss(nil)
    }
    
    private let presentAnimation: Animation = .smooth(duration: 0.34, extraBounce: 0.45)
    private let dismissAnimation: Animation = .smooth(duration: 0.25)
    
}

/// Closes the popup shown by a ``PopupContentPresenter`` and exposes the overlay's geometry.
///
/// Received by the presenter's content closure, and available to any view inside it
/// through the `\.popupPresenter` environment value.
///
/// It forwards `GeometryProxy` properties, so `presenter.size` and
/// `presenter.safeAreaInsets` work directly.
@MainActor
@dynamicMemberLookup
public struct PopupContentPresenterProxy {

    let container: GeometryProxy

    /// A closure called after the popup is removed.
    public typealias PostDismissAction = @MainActor () -> Void
    
    private let cancelAction: (PostDismissAction?) -> Void
    private let dismissAction: (PostDismissAction?) -> Void
    
    init(
        container: GeometryProxy,
        cancelAction: @escaping (PostDismissAction?) -> Void,
        dismissAction: @escaping (PostDismissAction?) -> Void
    ) {
        self.container = container
        self.cancelAction = cancelAction
        self.dismissAction = dismissAction
    }
    
    /// Closes the popup because the user backed out. Calls the presenter's `onCancel`.
    /// - Parameter completion: Called after the closing animation, or `nil`.
    public func cancel(_ completion: PostDismissAction? = nil) {
        cancelAction(completion)
    }

    /// Closes the popup because the user finished with it.
    /// - Parameter completion: Called after the closing animation, or `nil`.
    public func dismiss(_ completion: PostDismissAction? = nil) {
        dismissAction(completion)
    }

    /// Reads a property of the overlay's `GeometryProxy`.
    public subscript<T>(dynamicMember keyPath: KeyPath<GeometryProxy, T>) -> T {
        container[keyPath: keyPath]
    }
    
}

public extension EnvironmentValues {
    /// The proxy of the enclosing ``PopupContentPresenter``, or `nil` outside one.
    ///
    /// Lets views deep inside a popup close it:
    ///
    /// ```swift
    /// @Environment(\.popupPresenter) private var presenter
    ///
    /// Button("Close") { presenter?.dismiss() }
    /// ```
    @Entry var popupPresenter: PopupContentPresenterProxy?
}
