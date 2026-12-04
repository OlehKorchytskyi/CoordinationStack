import SwiftUI
import CoordinationStack

/// A centered confirmation card, shown with `popup` over a dimmed background.
///
/// `PopupContentPresenter` animates the card in and out. Its proxy has two ways to close:
/// `dismiss(_:)` (the user confirmed) and `cancel(_:)` (the user backed out).
/// Both take an optional closure that runs after the closing animation.
struct ConfirmDialog: View {

    let title: String
    let message: String
    let confirmTitle: String
    let onConfirm: () -> Void

    var body: some View {
        PopupContentPresenter(dimmed: true, backgroundTapCancels: true) { presenter in
            VStack(spacing: 16) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 12) {
                    Button("Cancel") {
                        presenter.cancel()
                    }
                    .buttonStyle(.bordered)

                    Button(confirmTitle, role: .destructive) {
                        // Run the action once the popup has finished closing.
                        presenter.dismiss { onConfirm() }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(24)
            .frame(maxWidth: 300)
            .background(.background, in: RoundedRectangle(cornerRadius: 20))
            .shadow(radius: 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.scale(scale: 0.8).combined(with: .opacity))
        }
    }
}

/// A small banner at the top of the screen, shown with `popup` without dimming.
struct Toast: View {

    let text: String

    var body: some View {
        PopupContentPresenter(dimmed: false) { _ in
            Text(text)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.thinMaterial, in: Capsule())
                .shadow(radius: 8)
                .padding(.top, 8)
                .frame(maxWidth: .infinity)
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}
