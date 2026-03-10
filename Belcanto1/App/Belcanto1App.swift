import SwiftUI
import SwiftData

@main
struct Belcanto1App: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            CalendarBook.self,
            DayEntry.self,
            Schedule.self,
            ScheduleNote.self,
            Conversation.self,
            Message.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    @AppStorage("appearanceMode") private var appearanceMode: Int = 0

    var body: some Scene {
        WindowGroup {
            CalendarPagerView()
                .modelContainer(sharedModelContainer)
                .preferredColorScheme(colorScheme)
        }
    }

    private var colorScheme: ColorScheme? {
        switch appearanceMode {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }
}
