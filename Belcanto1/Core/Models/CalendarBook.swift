import Foundation
import SwiftData

@Model
final class CalendarBook {
    @Attribute(.unique) var id: UUID
    var title: String
    var isMain: Bool
    var createdAt: Date
    var orderIndex: Int

    @Relationship(deleteRule: .cascade, inverse: \DayEntry.calendarBook)
    var dayEntries: [DayEntry] = []

    init(id: UUID = UUID(), title: String = "", isMain: Bool = false, createdAt: Date = Date(), orderIndex: Int = 0) {
        self.id = id
        self.title = title
        self.isMain = isMain
        self.createdAt = createdAt
        self.orderIndex = orderIndex
    }
}
