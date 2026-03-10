import SwiftUI
import SwiftData

struct DailyView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var allDayEntries: [DayEntry]
    let date: Date
    var calendarBook: CalendarBook?

    private var relevantEntries: [DayEntry] {
        if let book = calendarBook {
            return allDayEntries.filter { $0.calendarBook?.id == book.id }
        }
        return allDayEntries.filter { $0.calendarBook == nil }
    }

    @State private var dayEntryModel: DayEntry?
    @State private var showScheduleForm = false
    @State private var showChat = false
    @State private var selectedSchedule: Schedule?
    @State private var selectedConversation: Conversation?
    @State private var addScheduleSuggestedTime: Date?

    private let cal = Calendar.current
    private let timeColW: CGFloat = 44
    private let ptPerMin: CGFloat = 1.0
    private let minBlockH: CGFloat = 44
    private let maxBlockH: CGFloat = 120
    private let gapH: CGFloat = 36

    var body: some View {
        Group {
            if let entry = dayEntryModel {
                content(entry: entry)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle(dateString(from: date))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { loadDayEntry() }
    }

    private var schedulesForDate: [Schedule] {
        let dayStart = cal.startOfDay(for: date)
        let dayEnd = cal.date(byAdding: .day, value: 1, to: dayStart)!
        var result: [Schedule] = []
        for entry in relevantEntries {
            for sched in entry.schedules {
                if sched.isMultiDay {
                    let s = cal.startOfDay(for: sched.time)
                    let e = cal.startOfDay(for: sched.effectiveEndTime)
                    if s < dayEnd && e >= dayStart { result.append(sched) }
                } else {
                    if entry.date == dayStart { result.append(sched) }
                }
            }
        }
        return result.sorted { $0.timeOfDayMinutes < $1.timeOfDayMinutes }
    }

    private var groupedSchedules: [[Schedule]] {
        let scheds = schedulesForDate
        guard !scheds.isEmpty else { return [] }
        var groups: [[Schedule]] = []
        var current: [Schedule] = [scheds[0]]
        for i in 1..<scheds.count {
            if scheds[i].timeOfDayMinutes == current[0].timeOfDayMinutes {
                current.append(scheds[i])
            } else {
                groups.append(current)
                current = [scheds[i]]
            }
        }
        groups.append(current)
        return groups
    }

    // MARK: - Content

    private func content(entry: DayEntry) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    timelineView(entry: entry)
                    if !entry.conversations.isEmpty {
                        conversationsSection(entry: entry)
                    }
                }
                .padding(.vertical, 16)
            }

            bottomBar
        }
        .sheet(isPresented: $showScheduleForm) {
            ScheduleFormView(dayEntry: entry, calendarBook: calendarBook, suggestedTime: addScheduleSuggestedTime)
        }
        .fullScreenCover(isPresented: $showChat) {
            ChatView(contextDate: date, calendarBook: calendarBook)
        }
        .sheet(item: $selectedSchedule) { sched in
            ScheduleDetailView(schedule: sched)
        }
        .sheet(item: $selectedConversation) { conv in
            ChatView(contextDate: date, existingConversation: conv, calendarBook: calendarBook)
        }
    }

    // MARK: - Timeline

    private func timelineView(entry: DayEntry) -> some View {
        let groups = groupedSchedules
        let isToday = cal.isDateInToday(date)
        let nowMinutes = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())

        return VStack(spacing: 8) {
            if groups.isEmpty {
                emptyTimelineView
            } else {
                ForEach(Array(groups.enumerated()), id: \.offset) { gIdx, group in
                    if gIdx > 0 {
                        let prevGroup = groups[gIdx - 1]
                        let prevEnd = prevGroup.map(\.effectiveEndTime).max()!
                        let curStart = group[0].time
                        let gap = curStart.timeIntervalSince(prevEnd) / 60
                        if gap > 0 {
                            gapButton(at: prevEnd, isToday: isToday, nowMinutes: nowMinutes,
                                      startMinutes: minutesOfDay(prevEnd), endMinutes: minutesOfDay(curStart))
                        }
                    }

                    scheduleGroupRow(group, isToday: isToday, nowMinutes: nowMinutes)
                }

                let lastEnd = groups.last!.map(\.effectiveEndTime).max()!
                gapButton(at: lastEnd, isToday: isToday, nowMinutes: nowMinutes,
                          startMinutes: minutesOfDay(lastEnd), endMinutes: minutesOfDay(lastEnd))
            }
        }
        .padding(.horizontal, 16)
    }

    private var emptyTimelineView: some View {
        HStack(spacing: 12) {
            Text("스케줄 없음")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 80)
    }

    // MARK: - Schedule group row (same start time → horizontal)

    private func scheduleGroupRow(_ group: [Schedule], isToday: Bool, nowMinutes: Int) -> some View {
        let maxDuration = group.map { max(15, $0.effectiveEndTime.timeIntervalSince($0.time) / 60) }.max() ?? 30
        let h = max(minBlockH, min(CGFloat(maxDuration) * ptPerMin, maxBlockH))
        let startMin = minutesOfDay(group[0].time)
        let endMin = group.map { minutesOfDay($0.effectiveEndTime) }.max() ?? startMin
        let nowInBlock = isToday && nowMinutes >= startMin && nowMinutes < endMin

        return HStack(alignment: .top, spacing: 10) {
            ZStack(alignment: .top) {
                VStack(spacing: 0) {
                    Text(formatTime(group[0].time))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
                .frame(width: timeColW, height: h)

                if nowInBlock {
                    let frac = CGFloat(nowMinutes - startMin) / CGFloat(max(1, endMin - startMin))
                    currentTimeDot
                        .offset(y: frac * h)
                }
            }

            HStack(spacing: 6) {
                ForEach(group, id: \.id) { sched in
                    let dur = max(15, sched.effectiveEndTime.timeIntervalSince(sched.time) / 60)
                    let blockH = max(minBlockH, min(CGFloat(dur) * ptPerMin, maxBlockH))

                    Button { selectedSchedule = sched } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 4) {
                                Text(sched.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(2)
                                Spacer(minLength: 0)
                            }
                            if !sched.notes.isEmpty {
                                noteIndicators(for: sched)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(minHeight: blockH)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.06)))
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) { modelContext.delete(sched) } label: {
                            Label("삭제", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private func noteIndicators(for sched: Schedule) -> some View {
        HStack(spacing: 6) {
            let textNotes = sched.notes.filter { $0.imageData == nil }.count
            let photoNotes = sched.notes.filter { $0.imageData != nil }.count
            if textNotes > 0 {
                Label("\(textNotes)", systemImage: "note.text")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if photoNotes > 0 {
                Label("\(photoNotes)", systemImage: "photo")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Gap button

    private func gapButton(at time: Date, isToday: Bool, nowMinutes: Int, startMinutes: Int, endMinutes: Int) -> some View {
        let nowInGap = isToday && nowMinutes >= startMinutes && nowMinutes < endMinutes && endMinutes > startMinutes

        return HStack(alignment: .center, spacing: 10) {
            ZStack {
                Color.clear.frame(width: timeColW, height: gapH)
                if nowInGap {
                    currentTimeDot
                }
            }

            Button {
                addScheduleSuggestedTime = time
                showScheduleForm = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .frame(height: gapH)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.secondary.opacity(0.15), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Current time dot

    private var currentTimeDot: some View {
        Circle()
            .fill(Color.red)
            .frame(width: 8, height: 8)
            .modifier(PulseModifier())
    }

    // MARK: - Conversations

    private func conversationsSection(entry: DayEntry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("대화")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, timeColW + 26)

            ForEach(sortedConversations(entry), id: \.id) { conv in
                HStack(spacing: 10) {
                    Color.clear.frame(width: timeColW)
                    Button { selectedConversation = conv } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "bubble.left.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Text(conversationTitle(conv))
                                .font(.subheadline)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                            Text("\(conv.messages.count)")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(Color.orange.opacity(0.7)))
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.orange.opacity(0.06)))
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) { modelContext.delete(conv) } label: {
                            Label("삭제", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 16) {
            Button {
                addScheduleSuggestedTime = nil
                showScheduleForm = true
            } label: {
                Label("스케줄 추가", systemImage: "plus.circle.fill")
                    .font(.subheadline)
            }
            Spacer()
            Button { showChat = true } label: {
                Text("메시지")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    // MARK: - Helpers

    private func sortedConversations(_ entry: DayEntry) -> [Conversation] {
        entry.conversations.sorted { $0.createdAt < $1.createdAt }
    }

    private func conversationTitle(_ conv: Conversation) -> String {
        if let first = conv.sortedMessages.first(where: { $0.role == "user" }) {
            let text = first.content.prefix(30)
            return text.count < first.content.count ? "\(text)…" : String(text)
        }
        return "대화"
    }

    private func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    private func minutesOfDay(_ d: Date) -> Int {
        cal.component(.hour, from: d) * 60 + cal.component(.minute, from: d)
    }

    private func loadDayEntry() {
        let start = cal.startOfDay(for: date)
        if let existing = relevantEntries.first(where: { $0.date == start }) {
            dayEntryModel = existing
            return
        }
        let entry = DayEntry(date: date, calendarBook: calendarBook)
        modelContext.insert(entry)
        if let book = calendarBook { book.dayEntries.append(entry) }
        dayEntryModel = entry
    }

    private func dateString(from d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M월 d일 EEEE"
        return f.string(from: d)
    }
}

// MARK: - Pulse animation

private struct PulseModifier: ViewModifier {
    @State private var pulse = false

    func body(content: Content) -> some View {
        content
            .opacity(pulse ? 0.3 : 1.0)
            .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: pulse)
            .onAppear { pulse = true }
    }
}
