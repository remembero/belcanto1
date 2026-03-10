import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    var calendarBook: CalendarBook?
    @AppStorage("calendarStartDayOfWeek") private var startDayOfWeek: Int = 0
    @AppStorage("fontSizeOffset") private var fontSizeOffset: Int = 0
    @AppStorage("appearanceMode") private var appearanceMode: Int = 0
    @AppStorage("defaultDurationMinutes") private var defaultDuration: Int = 60
    @AppStorage("sundayColorIndex") private var sundayColorIndex: Int = 1
    @AppStorage("saturdayColorIndex") private var saturdayColorIndex: Int = 2
    @AppStorage("showPhotoThumbnails") private var showPhotoThumbnails: Bool = false

    private let weekdayLabels = ["일", "월", "화", "수", "목", "금", "토"]
    private let offsetRange = -2...4

    var body: some View {
        NavigationStack {
            settingsList
                .navigationTitle("설정")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("완료") { dismiss() }
                    }
                }
        }
    }

    private var settingsList: some View {
        List {
            if calendarBook != nil {
                calendarTitleSection
            }
            appearanceSection
            fontSizeSection
            thumbnailSection
            weekdayColorSection
            durationSection
            startDaySection
            if calendarBook != nil {
                deleteCalendarSection
            }
        }
    }

    // MARK: - Weekday colors

    static let colorOptions: [(Int, String, Color?)] = [
        (0, "기본", nil),
        (1, "빨강", .red),
        (2, "파랑", .blue),
        (3, "주황", .orange),
        (4, "초록", .green),
        (5, "보라", .purple),
        (6, "분홍", .pink),
    ]

    static func weekdayColor(for index: Int) -> Color? {
        colorOptions.first { $0.0 == index }?.2
    }

    private var weekdayColorSection: some View {
        Section {
            colorPicker(label: "일요일", selection: $sundayColorIndex)
            colorPicker(label: "토요일", selection: $saturdayColorIndex)
        } header: {
            Text("요일 색상")
        }
    }

    private func colorPicker(label: String, selection: Binding<Int>) -> some View {
        HStack {
            Text(label)
            Spacer()
            HStack(spacing: 8) {
                ForEach(Self.colorOptions, id: \.0) { idx, _, color in
                    Button {
                        selection.wrappedValue = idx
                    } label: {
                        Circle()
                            .fill(color ?? Color.primary)
                            .frame(width: 24, height: 24)
                            .overlay {
                                if selection.wrappedValue == idx {
                                    Circle().stroke(Color.accentColor, lineWidth: 2.5)
                                        .frame(width: 30, height: 30)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Photo thumbnails

    private var thumbnailSection: some View {
        Section {
            Toggle("월력에 사진 표시", isOn: $showPhotoThumbnails)
        } footer: {
            Text("스케줄 노트에 사진이 있을 때, 월력에 여유 공간이 있으면 썸네일을 표시합니다.")
        }
    }

    // MARK: - Default duration

    private var durationSection: some View {
        Section {
            Picker("기본 일정 시간", selection: $defaultDuration) {
                Text("30분").tag(30)
                Text("1시간").tag(60)
                Text("1시간 30분").tag(90)
                Text("2시간").tag(120)
                Text("2시간 30분").tag(150)
                Text("3시간").tag(180)
            }
        } header: {
            Text("스케줄")
        } footer: {
            Text("새 스케줄 추가 시 기본 종료 시간을 설정합니다.")
        }
    }

    // MARK: - Appearance

    private let appearanceOptions: [(Int, String, String)] = [
        (0, "시스템 설정", "circle.lefthalf.filled"),
        (1, "라이트 모드", "sun.max"),
        (2, "다크 모드", "moon"),
    ]

    private var appearanceSection: some View {
        Section {
            ForEach(appearanceOptions, id: \.0) { mode, label, icon in
                Button { appearanceMode = mode } label: {
                    HStack {
                        Image(systemName: icon)
                            .frame(width: 24)
                        Text(label)
                        Spacer()
                        if appearanceMode == mode {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                }
            }
        } header: {
            Text("화면 모드")
        }
    }

    // MARK: - Font size

    private var fontSizeSection: some View {
        Section {
            HStack {
                Button { if fontSizeOffset > offsetRange.lowerBound { fontSizeOffset -= 1 } } label: {
                    Image(systemName: "textformat.size.smaller")
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.primary.opacity(0.06)))
                }
                .buttonStyle(.plain)
                .disabled(fontSizeOffset <= offsetRange.lowerBound)

                Spacer()

                VStack(spacing: 4) {
                    Text("가나다")
                        .font(.system(size: CGFloat(12 + fontSizeOffset), weight: .regular, design: .rounded))
                    Text(fontSizeLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button { if fontSizeOffset < offsetRange.upperBound { fontSizeOffset += 1 } } label: {
                    Image(systemName: "textformat.size.larger")
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.primary.opacity(0.06)))
                }
                .buttonStyle(.plain)
                .disabled(fontSizeOffset >= offsetRange.upperBound)
            }
            .padding(.vertical, 4)
        } header: {
            Text("글자 크기")
        } footer: {
            Text("월력의 모든 텍스트 크기를 조절합니다.")
        }
    }

    private var fontSizeLabel: String {
        switch fontSizeOffset {
        case ...(-2): return "가장 작게"
        case -1: return "작게"
        case 0: return "기본"
        case 1: return "크게"
        case 2: return "더 크게"
        case 3: return "매우 크게"
        default: return "가장 크게"
        }
    }

    // MARK: - Start day

    private var startDaySection: some View {
        Section {
            ForEach(0..<7, id: \.self) { index in
                startDayRow(index: index)
            }
        } header: {
            Text("시작 요일")
        } footer: {
            Text("월력에서 한 주가 시작하는 요일을 선택합니다.")
        }
    }

    private func startDayRow(index: Int) -> some View {
        Button { startDayOfWeek = index } label: {
            HStack {
                Text("\(weekdayLabels[index])요일부터 시작")
                Spacer()
                if startDayOfWeek == index {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
    }

    // MARK: - Calendar title

    @State private var calendarTitle: String = ""

    private var calendarTitleSection: some View {
        Section {
            TextField("월력 제목", text: $calendarTitle)
                .onAppear { calendarTitle = calendarBook?.title ?? "" }
                .onChange(of: calendarTitle) { _, newVal in
                    calendarBook?.title = newVal
                }
        } header: {
            Text("월력 제목")
        } footer: {
            Text("연월 표시 옆에 제목이 함께 표시됩니다.")
        }
    }

    // MARK: - Delete calendar

    @State private var showDeleteConfirm = false

    private var deleteCalendarSection: some View {
        Section {
            Button(role: .destructive) { showDeleteConfirm = true } label: {
                HStack {
                    Image(systemName: "trash")
                    Text("이 월력 삭제")
                }
            }
            .confirmationDialog("이 월력을 삭제하시겠습니까?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("삭제", role: .destructive) {
                    if let book = calendarBook {
                        modelContext.delete(book)
                    }
                    dismiss()
                }
            } message: {
                Text("월력에 포함된 모든 스케줄과 대화가 함께 삭제됩니다.")
            }
        }
    }
}
