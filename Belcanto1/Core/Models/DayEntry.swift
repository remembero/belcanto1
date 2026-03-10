import Foundation
import SwiftData

@Model
final class DayEntry {
    var date: Date

    @Relationship(deleteRule: .cascade, inverse: \Schedule.dayEntry)
    var schedules: [Schedule] = []

    @Relationship(deleteRule: .cascade, inverse: \Conversation.dayEntry)
    var conversations: [Conversation] = []

    var calendarBook: CalendarBook?

    init(date: Date, calendarBook: CalendarBook? = nil) {
        self.date = Calendar.current.startOfDay(for: date)
        self.calendarBook = calendarBook
    }

    var sortedSchedules: [Schedule] {
        schedules.sorted { $0.timeOfDayMinutes < $1.timeOfDayMinutes }
    }
}
