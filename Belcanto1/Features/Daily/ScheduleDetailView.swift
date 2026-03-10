import SwiftUI
import SwiftData
import PhotosUI

struct ScheduleDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var schedule: Schedule

    @State private var newNoteText = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var pendingImageData: Data?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                notesList
                inputArea
            }
            .navigationTitle(schedule.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
            .onChange(of: selectedPhoto) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self) {
                        pendingImageData = data
                    }
                }
            }
        }
    }

    private var sortedNotes: [ScheduleNote] {
        schedule.notes.sorted { $0.createdAt < $1.createdAt }
    }

    private var notesList: some View {
        ScrollViewReader { proxy in
            List {
                if sortedNotes.isEmpty {
                    Text("기록이 없습니다.\n아래에서 메모나 사진을 추가해 보세요.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                        .listRowBackground(Color.clear)
                        .padding(.vertical, 40)
                }
                ForEach(sortedNotes, id: \.id) { note in
                    noteRow(note)
                        .id(note.id)
                }
                .onDelete { offsets in
                    let notes = sortedNotes
                    for i in offsets where i < notes.count {
                        modelContext.delete(notes[i])
                    }
                }
            }
            .listStyle(.plain)
            .onChange(of: schedule.notes.count) { _, _ in
                if let last = sortedNotes.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }

    private func noteRow(_ note: ScheduleNote) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let data = note.imageData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            if !note.content.isEmpty {
                Text(note.content)
                    .font(.subheadline)
            }
            Text(timeString(note.createdAt))
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }

    private var inputArea: some View {
        VStack(spacing: 0) {
            if let data = pendingImageData, let uiImage = UIImage(data: data) {
                HStack {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 60)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    Button { pendingImageData = nil } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top, 8)
            }

            HStack(alignment: .bottom, spacing: 10) {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Image(systemName: "photo")
                        .font(.title3)
                        .foregroundStyle(Color.accentColor)
                }

                TextField("메모 입력", text: $newNoteText, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(1...4)

                Button { addNote() } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                }
                .disabled(newNoteText.trimmingCharacters(in: .whitespaces).isEmpty && pendingImageData == nil)
            }
            .padding()
            .background(.bar)
        }
    }

    private func addNote() {
        let text = newNoteText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty || pendingImageData != nil else { return }

        let note = ScheduleNote(content: text, imageData: pendingImageData, schedule: schedule)
        schedule.notes.append(note)
        modelContext.insert(note)

        newNoteText = ""
        pendingImageData = nil
        selectedPhoto = nil
    }

    private func timeString(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M/d HH:mm"
        return f.string(from: d)
    }
}
