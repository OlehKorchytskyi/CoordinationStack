import SwiftUI


/// Lets a popup run its own closing step, such as an animation, before it is removed.
///
/// ``PopupContentPresenter`` uses it to play its dismissal animation. You don't need it
/// unless you build your own popup presenter.
public struct PopupDismissalOverride: Equatable, Sendable {
    
    /// Not overwritten popup dismissal does nothing and just calls dismissal closure to dismiss popup
    static let notOverridden = PopupDismissalOverride(dismissal: { $0() })
    
    // Overridden popup dismissal REQUIRED to call dismissal closure after they finished
    static func overridden(_ dismissal: @MainActor @Sendable @escaping (@escaping SuperCall) -> Void) -> PopupDismissalOverride {
        PopupDismissalOverride(dismissal: dismissal)
    }
    
    typealias SuperCall = @MainActor () -> Void
    private let dismissal: @MainActor @Sendable (@escaping SuperCall) -> Void
    
    private init(dismissal: @MainActor @escaping @Sendable (@escaping SuperCall) -> Void) {
        self.dismissal = dismissal
    }
    
    private let id = UUID()
    
    public static func == (lhs: PopupDismissalOverride, rhs: PopupDismissalOverride) -> Bool {
        lhs.id == rhs.id
    }
}

public extension PopupDismissalOverride {
    
    /// Runs the popup's closing step, then calls `dismissAction` to remove the popup.
    ///
    /// - Parameter dismissAction: Removes the popup. Called once the closing step has finished.
    @MainActor func perform(dismissAction: @MainActor @escaping () -> Void) {
        dismissal(dismissAction)
    }
}

enum PopupDismissalOverrideKey: PreferenceKey {
    static let defaultValue: PopupDismissalOverride = .notOverridden
    
    static func reduce(value: inout PopupDismissalOverride, nextValue: () -> PopupDismissalOverride) {
        value = nextValue()
    }
}
