import Foundation
import SwiftData

@Model
final class Conversation {
    @Attribute(.unique) var id: UUID
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Message.conversation)
    var messages: [Message] = []

    var dayEntry: DayEntry?

    init(id: UUID = UUID(), createdAt: Date = Date(), dayEntry: DayEntry? = nil) {
        self.id = id
        self.createdAt = createdAt
        self.dayEntry = dayEntry
    }

    var sortedMessages: [Message] {
        messages.sorted { $0.createdAt < $1.createdAt }
    }
}
