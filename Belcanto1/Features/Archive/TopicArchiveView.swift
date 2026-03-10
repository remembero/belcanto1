import SwiftUI
import SwiftData

enum ArchiveMode: Hashable {
    case day(Date)
    case week(Date)
    case month(Date)
}

struct TopicArchiveView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let mode: ArchiveMode

    private let cal = Calendar.current

    var body: some View {
        NavigationStack {
            List {
                ForEach(conversationsForMode(), id: \.id) { conv in
                    Section {
                        ForEach(conv.sortedMessages, id: \.id) { msg in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(msg.role == "user" ? "나" : "AI")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(msg.content)
                                    .font(.subheadline)
                            }
                            .padding(.vertical, 4)
                        }
                    } header: {
                        Text(dateString(conv.createdAt))
                            .font(.caption)
                    }
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }

    private var navigationTitle: String {
        switch mode {
        case .day: return "이 날의 주제"
        case .week: return "이 주의 주제"
        case .month: return "이 달의 주제"
        }
    }

    private func conversationsForMode() -> [Conversation] {
        let (start, end) = dateRange()
        let desc = FetchDescriptor<DayEntry>(predicate: #Predicate<DayEntry> { $0.date >= start && $0.date < end })
        let entries = (try? modelContext.fetch(desc)) ?? []
        return entries
            .flatMap { $0.conversations }
            .filter { !$0.messages.isEmpty }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private func dateRange() -> (Date, Date) {
        switch mode {
        case .day(let d):
            let start = cal.startOfDay(for: d)
            let end = cal.date(byAdding: .day, value: 1, to: start)!
            return (start, end)
        case .week(let d):
            let start = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: d))!
            let end = cal.date(byAdding: .day, value: 7, to: start)!
            return (start, end)
        case .month(let d):
            let start = cal.date(from: cal.dateComponents([.year, .month], from: d))!
            let end = cal.date(byAdding: .month, value: 1, to: start)!
            return (start, end)
        }
    }

    private func dateString(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M/d HH:mm"
        return f.string(from: d)
    }
}
