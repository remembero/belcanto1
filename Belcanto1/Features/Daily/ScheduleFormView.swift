import SwiftUI
import SwiftData

struct ScheduleFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let dayEntry: DayEntry
    var calendarBook: CalendarBook?
    var suggestedTime: Date?
    @AppStorage("defaultDurationMinutes") private var defaultDuration: Int = 60

    @State private var title = ""
    @State private var isAllDay = false
    @State private var startDate = Date()
    @State private var endDate = Date()

    private let cal = Calendar.current

    var body: some View {
        NavigationStack {
            Form {
                TextField("일정 이름", text: $title)
                Toggle("종일", isOn: $isAllDay)
                if isAllDay {
                    DatePicker("시작일", selection: $startDate, displayedComponents: .date)
                    DatePicker("종료일", selection: $endDate, in: startDate..., displayedComponents: .date)
                } else {
                    DatePicker("시작", selection: $startDate, displayedComponents: [.date, .hourAndMinute])
                    DatePicker("종료", selection: $endDate, in: startDate..., displayedComponents: [.date, .hourAndMinute])
                }
            }
            .navigationTitle("스케줄 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { initDates() }
            .onChange(of: isAllDay) { _, allDay in
                if allDay {
                    startDate = cal.startOfDay(for: startDate)
                    endDate = cal.startOfDay(for: endDate)
                    if endDate < startDate { endDate = startDate }
                } else {
                    var comps = cal.dateComponents([.year, .month, .day], from: startDate)
                    comps.hour = 9; comps.minute = 0
                    startDate = cal.date(from: comps) ?? startDate
                    endDate = cal.date(byAdding: .minute, value: defaultDuration, to: startDate) ?? startDate
                }
            }
            .onChange(of: startDate) { _, new in
                if endDate <= new {
                    endDate = isAllDay ? new : (cal.date(byAdding: .minute, value: defaultDuration, to: new) ?? new)
                }
            }
        }
    }

    private func initDates() {
        if let suggested = suggestedTime {
            startDate = suggested
        } else {
            let entryDate = dayEntry.date
            if cal.isDateInToday(entryDate) {
                let minute = (cal.component(.minute, from: Date()) / 30) * 30
                var comps = cal.dateComponents([.year, .month, .day, .hour], from: Date())
                comps.minute = minute
                startDate = cal.date(from: comps) ?? Date()
            } else {
                var comps = cal.dateComponents([.year, .month, .day], from: entryDate)
                comps.hour = 9; comps.minute = 0
                startDate = cal.date(from: comps) ?? entryDate
            }
        }
        endDate = cal.date(byAdding: .minute, value: defaultDuration, to: startDate) ?? startDate
    }

    private func save() {
        let t = title.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }

        var start = startDate
        var end = endDate
        if isAllDay {
            start = cal.startOfDay(for: startDate)
            end = cal.startOfDay(for: endDate)
        }

        let targetEntry = findOrCreateEntry(for: start)
        let schedule = Schedule(title: t, time: start, endTime: end, isAllDay: isAllDay, dayEntry: targetEntry)
        targetEntry.schedules.append(schedule)
        dismiss()
    }

    private func findOrCreateEntry(for date: Date) -> DayEntry {
        let start = cal.startOfDay(for: date)
        let desc = FetchDescriptor<DayEntry>(predicate: #Predicate<DayEntry> { $0.date == start })
        let all = (try? modelContext.fetch(desc)) ?? []
        if let existing = all.first(where: { $0.calendarBook?.id == calendarBook?.id }) {
            return existing
        }
        let entry = DayEntry(date: date, calendarBook: calendarBook)
        modelContext.insert(entry)
        if let book = calendarBook { book.dayEntries.append(entry) }
        return entry
    }
}
