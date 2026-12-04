import SwiftUI
import CoordinationStack

/// A distraction-free screen for one todo, presented as a full-screen sheet.
struct FocusView: View {

    let todoID: Todo.ID

    @EnvironmentObject private var store: TodoStore

    var body: some View {
        // `CoordinationStack { navigate in ... }` hands you the navigation proxy directly,
        // which is handy for small screens that do not need their own view type.
        CoordinationStack { navigate in
            VStack(spacing: 32) {
                Spacer()

                Image(systemName: "scope")
                    .font(.system(size: 64))
                    .foregroundStyle(.tint)

                Text(store.todo(with: todoID)?.title ?? "")
                    .font(.largeTitle.weight(.bold))
                    .multilineTextAlignment(.center)

                Spacer()

                Button {
                    if store.todo(with: todoID)?.isDone == false {
                        store.toggle(todoID)
                    }
                    // DISMISS ROOT: close the full-screen sheet.
                    navigate.dismissRoot()
                } label: {
                    Text("Done!")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding(32)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        navigate.dismissRoot()
                    }
                }
            }
        }
    }
}
