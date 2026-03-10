import Foundation
import SwiftData

@Model
final class Schedule {
    @Attribute(.unique) var id: UUID
    var title: String
    var time: Date
    var endTime: Date = Date()
    var isAllDay: Bool = false
    var dayEntry: DayEntry?

    @Relationship(deleteRule: .cascade, inverse: \ScheduleNote.schedule)
    var notes: [ScheduleNote] = []

    init(id: UUID = UUID(), title: String, time: Date, endTime: Date? = nil, isAllDay: Bool = false, dayEntry: DayEntry? = nil) {
        self.id = id
        self.title = title
        self.time = time
        self.endTime = endTime ?? Calendar.current.date(byAdding: .hour, value: 1, to: time)!
        self.isAllDay = isAllDay
        self.dayEntry = dayEntry
    }

    var effectiveEndTime: Date {
        endTime > time ? endTime : Calendar.current.date(byAdding: .hour, value: 1, to: time)!
    }

    var isMultiDay: Bool {
        !Calendar.current.isDate(time, inSameDayAs: effectiveEndTime)
    }

    var timeOfDayMinutes: Int {
        let cal = Calendar.current
        return cal.component(.hour, from: time) * 60 + cal.component(.minute, from: time)
    }
}
