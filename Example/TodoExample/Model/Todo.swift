import Foundation

struct Todo: Identifiable, Hashable {
    let id: UUID
    var title: String
    var notes: String
    var tag: String
    var isDone: Bool

    init(id: UUID = UUID(), title: String, notes: String = "", tag: String, isDone: Bool = false) {
        self.id = id
        self.title = title
        self.notes = notes
        self.tag = tag
        self.isDone = isDone
    }

    static let tags = ["Home", "Work", "Personal"]
}
