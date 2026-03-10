import Foundation
import SwiftData

@Model
final class ScheduleNote {
    @Attribute(.unique) var id: UUID
    var content: String
    @Attribute(.externalStorage) var imageData: Data?
    var createdAt: Date
    var schedule: Schedule?

    init(id: UUID = UUID(), content: String = "", imageData: Data? = nil, createdAt: Date = Date(), schedule: Schedule? = nil) {
        self.id = id
        self.content = content
        self.imageData = imageData
        self.createdAt = createdAt
        self.schedule = schedule
    }
}
