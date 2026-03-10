import SwiftUI
import SwiftData

struct ChatView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let contextDate: Date
    var existingConversation: Conversation?
    var calendarBook: CalendarBook?

    @State private var inputText = ""
    @State private var currentConversation: Conversation?
    @State private var isSending = false

    private let cal = Calendar.current
    private var aiClient: AIClientProtocol {
        AIClientConfig.useMock ? MockAIClient() : OpenAIClient()
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                messagesList
                inputBar
            }
            .navigationTitle("메시지")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { saveAndDismiss() }
                }
            }
        }
        .onAppear { prepareConversation() }
    }

    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if let conv = currentConversation {
                        ForEach(conv.sortedMessages) { msg in
                            MessageBubbleView(role: msg.role, content: msg.content)
                                .id(msg.id)
                        }
                    }
                }
                .padding()
            }
            .onChange(of: currentConversation?.messages.count ?? 0) { _, _ in
                if let last = currentConversation?.sortedMessages.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 12) {
            TextField("메시지", text: $inputText, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...4)
            Button { sendMessage() } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
            }
            .disabled(inputText.trimmingCharacters(in: .whitespaces).isEmpty || isSending)
        }
        .padding()
        .background(.bar)
    }

    private func findOrCreateDayEntry() -> DayEntry {
        let start = cal.startOfDay(for: contextDate)
        let desc = FetchDescriptor<DayEntry>(predicate: #Predicate<DayEntry> { $0.date == start })
        let all = (try? modelContext.fetch(desc)) ?? []
        if let existing = all.first(where: { $0.calendarBook?.id == calendarBook?.id }) {
            return existing
        }
        let entry = DayEntry(date: contextDate, calendarBook: calendarBook)
        modelContext.insert(entry)
        if let book = calendarBook { book.dayEntries.append(entry) }
        return entry
    }

    private func prepareConversation() {
        if let existing = existingConversation {
            currentConversation = existing
            return
        }
        let entry = findOrCreateDayEntry()
        let conv = Conversation(dayEntry: entry)
        modelContext.insert(conv)
        entry.conversations.append(conv)
        currentConversation = conv
    }

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty, let conv = currentConversation else { return }

        let userMsg = Message(role: "user", content: text, conversation: conv)
        conv.messages.append(userMsg)
        modelContext.insert(userMsg)
        inputText = ""
        isSending = true

        Task {
            do {
                let response = try await aiClient.send(message: text)
                await MainActor.run {
                    let reply = Message(role: "assistant", content: response, conversation: conv)
                    conv.messages.append(reply)
                    modelContext.insert(reply)
                    isSending = false
                }
            } catch {
                await MainActor.run {
                    let errMsg = Message(role: "assistant", content: "오류가 발생했습니다.", conversation: conv)
                    conv.messages.append(errMsg)
                    modelContext.insert(errMsg)
                    isSending = false
                }
            }
        }
    }

    private func saveAndDismiss() {
        if let conv = currentConversation, conv.messages.isEmpty {
            modelContext.delete(conv)
        }
        try? modelContext.save()
        dismiss()
    }
}
