import SwiftUI
import SwiftData

struct SettingsItem: Identifiable {
    let id = UUID()
    let calendarBook: CalendarBook?
}

struct CalendarPagerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CalendarBook.orderIndex) private var calendarBooks: [CalendarBook]
    @State private var selectedPage = 0

    @State private var selectedDate: IdentifiableDate?
    @State private var chatDate: IdentifiableDate?
    @State private var showArchive = false
    @State private var archiveMode: ArchiveMode = .day(Date())
    @State private var settingsItem: SettingsItem?
    @State private var navCalendarBook: CalendarBook?
    @State private var scheduleFormEntry: DayEntry?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                TabView(selection: $selectedPage) {
                    MonthlyView(
                        calendarBook: nil,
                        onSelectDate: { selectDate($0, book: nil) },
                        onOpenChat: { openChat(book: nil) },
                        onOpenSettings: { openSettings(book: nil) },
                        onOpenArchive: { openArchive($0) },
                        onSwipePage: { swipePage($0) },
                        onAddSchedule: { addSchedule(for: $0, book: nil) }
                    )
                    .tag(0)

                    ForEach(Array(calendarBooks.enumerated()), id: \.element.id) { index, book in
                        MonthlyView(
                            calendarBook: book,
                            onSelectDate: { selectDate($0, book: book) },
                            onOpenChat: { openChat(book: book) },
                            onOpenSettings: { openSettings(book: book) },
                            onOpenArchive: { openArchive($0) },
                            onSwipePage: { swipePage($0) },
                            onAddSchedule: { addSchedule(for: $0, book: book) }
                        )
                        .tag(index + 1)
                    }

                    AddCalendarPage { addCalendar() }
                        .tag(calendarBooks.count + 1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                pageDots
            }
            .navigationBarHidden(true)
            .navigationDestination(item: $selectedDate) { d in
                DailyView(date: d.date, calendarBook: navCalendarBook)
            }
            .fullScreenCover(item: $chatDate) { d in
                ChatView(contextDate: d.date, calendarBook: navCalendarBook)
            }
            .sheet(isPresented: $showArchive) {
                TopicArchiveView(mode: archiveMode)
            }
            .sheet(item: $settingsItem) { item in
                SettingsView(calendarBook: item.calendarBook)
            }
            .sheet(item: $scheduleFormEntry) { entry in
                ScheduleFormView(dayEntry: entry, calendarBook: navCalendarBook)
            }
        }
    }

    // MARK: - Navigation helpers

    private func selectDate(_ date: Date, book: CalendarBook?) {
        navCalendarBook = book
        selectedDate = IdentifiableDate(date: date)
    }

    private func openChat(book: CalendarBook?) {
        navCalendarBook = book
        chatDate = IdentifiableDate(date: Date())
    }

    private func openSettings(book: CalendarBook?) {
        settingsItem = SettingsItem(calendarBook: book)
    }

    private func openArchive(_ mode: ArchiveMode) {
        archiveMode = mode
        showArchive = true
    }

    private func addSchedule(for date: Date, book: CalendarBook?) {
        navCalendarBook = book
        let start = Calendar.current.startOfDay(for: date)
        let desc = FetchDescriptor<DayEntry>(predicate: #Predicate<DayEntry> { $0.date == start })
        let all = (try? modelContext.fetch(desc)) ?? []
        if let existing = all.first(where: { $0.calendarBook?.id == book?.id }) {
            scheduleFormEntry = existing
        } else {
            let entry = DayEntry(date: date, calendarBook: book)
            modelContext.insert(entry)
            if let b = book { b.dayEntries.append(entry) }
            scheduleFormEntry = entry
        }
    }

    private func swipePage(_ direction: Int) {
        let maxPage = calendarBooks.count + 1
        let target = selectedPage + direction
        guard target >= 0, target <= maxPage else { return }
        withAnimation(.easeInOut(duration: 0.25)) { selectedPage = target }
    }

    // MARK: - Page dots

    private var calendarCount: Int { calendarBooks.count + 1 }

    private var pageDots: some View {
        HStack(spacing: 6) {
            ForEach(0..<calendarCount, id: \.self) { i in
                Circle()
                    .fill(i == selectedPage ? Color.primary : Color.primary.opacity(0.15))
                    .frame(width: 6, height: 6)
            }
        }
        .padding(.vertical, 10)
        .opacity(calendarCount > 1 || selectedPage > 0 ? 1 : 0.4)
    }

    // MARK: - Add calendar

    private func addCalendar() {
        let order = (calendarBooks.map(\.orderIndex).max() ?? 0) + 1
        let book = CalendarBook(orderIndex: order)
        modelContext.insert(book)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation { selectedPage = calendarBooks.count }
        }
    }
}
