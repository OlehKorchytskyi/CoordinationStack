import SwiftUI

public extension EnvironmentValues {
    /// Presents a view as a full-screen sheet from the current ``CoordinationStack``.
    ///
    /// ```swift
    /// @Environment(\.fullScreenSheet) private var fullScreenSheet
    ///
    /// fullScreenSheet { PlayerView() }
    /// ```
    @Entry var fullScreenSheet = SheetProxy(supported: false, sheet: { _ in })
}
