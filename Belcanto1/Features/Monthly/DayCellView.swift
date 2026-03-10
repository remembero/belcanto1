import SwiftUI
import SwiftData

struct DayCellView: View {
    let date: Date
    let schedules: [Schedule]
    var conversationCount: Int = 0
    let isCurrentMonth: Bool
    let isToday: Bool
    var inset: CGFloat = 6
    var fontOffset: Int = 0
    var multiDayLanes: Int = 0
    var weekdayColor: Color?
    var showThumbnails: Bool = false
    let onTap: () -> Void
    var onLongPress: (() -> Void)?

    private let maxBlocks = 5
    private let blockH: CGFloat = 16
    private let blockGap: CGFloat = 2
    private let cal = Calendar.current

    private var dayNumberH: CGFloat { CGFloat(12 + fontOffset) + 6 }

    private var visibleMaxBlocks: Int {
        max(1, maxBlocks - multiDayLanes)
    }

    var body: some View {
        (isToday ? Color.accentColor.opacity(0.06) : Color.clear)
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
            .onLongPressGesture(minimumDuration: 0.5) {
                onLongPress?()
            }
            .overlay(alignment: .topLeading) {
                cellContent
            }
            .clipped()
            .accessibilityLabel(a11yLabel)
            .accessibilityAddTraits(.isButton)
    }

    private var cellContent: some View {
        VStack(alignment: .leading, spacing: 2) {
            dayNumber
            if multiDayLanes > 0 {
                Color.clear.frame(height: CGFloat(multiDayLanes) * (blockH + blockGap))
            }
            scheduleBlocks
        }
        .padding(.top, 4)
        .allowsHitTesting(false)
    }

    private var dayNumber: some View {
        Text("\(cal.component(.day, from: date))")
            .font(.system(size: CGFloat(12 + fontOffset), weight: isToday ? .semibold : .regular, design: .rounded))
            .foregroundStyle(dayColor)
            .frame(height: dayNumberH)
            .padding(.leading, inset)
    }

    private var dayColor: Color {
        if !isCurrentMonth {
            return weekdayColor?.opacity(0.35) ?? .secondary.opacity(0.5)
        }
        if isToday { return .accentColor }
        return weekdayColor ?? .primary
    }

    private var blockAreaHeight: CGFloat {
        let n = visibleMaxBlocks
        return blockH * CGFloat(n) + blockGap * CGFloat(max(0, n - 1))
    }

    private var scheduleBlocks: some View {
        let items = blockItems()
        return ZStack(alignment: .topLeading) {
            Color.clear.frame(height: blockAreaHeight)
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: blockGap) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        blockLabel(item)
                    }
                }
            }
        }
        .padding(.trailing, inset)
        .frame(height: blockAreaHeight)
        .opacity(isCurrentMonth ? 1 : 0.4)
    }

    @ViewBuilder
    private func blockLabel(_ item: BlockItem) -> some View {
        switch item.kind {
        case .schedule(let title, let noteCount, let photoCount):
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.primary.opacity(0.07))
                .frame(maxWidth: .infinity)
                .frame(height: blockH)
                .overlay(alignment: .leading) {
                    HStack(spacing: 2) {
                        Text(title)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .font(.system(size: CGFloat(10 + fontOffset), design: .rounded))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 0)
                        if noteCount > 0 {
                            Image(systemName: "note.text")
                                .font(.system(size: CGFloat(7 + fontOffset)))
                                .foregroundStyle(.secondary)
                        }
                        if photoCount > 0 {
                            Image(systemName: "photo")
                                .font(.system(size: CGFloat(7 + fontOffset)))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .clipped()

        case .conversation(let count):
            HStack(spacing: 3) {
                Image(systemName: "bubble.left.fill")
                    .font(.system(size: CGFloat(8 + fontOffset)))
                Text("\(count)")
                    .font(.system(size: CGFloat(10 + fontOffset), weight: .medium, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: blockH)
            .padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 3).fill(Color.orange))

        case .overflow(let schedExtra, let convCount):
            HStack(spacing: 6) {
                Text("+\(schedExtra)")
                    .font(.system(size: CGFloat(10 + fontOffset), weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                if convCount > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: CGFloat(8 + fontOffset)))
                        Text("\(convCount)")
                            .font(.system(size: CGFloat(10 + fontOffset), weight: .medium, design: .rounded))
                    }
                    .foregroundStyle(.orange)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: blockH)
            .padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 3).fill(Color.primary.opacity(0.07)))

        case .photo(let data):
            if let uiImage = UIImage(data: data) {
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private enum BlockKind {
        case schedule(title: String, noteCount: Int, photoCount: Int)
        case conversation(Int)
        case overflow(schedExtra: Int, convCount: Int)
        case photo(Data)
    }

    private struct BlockItem {
        let kind: BlockKind
    }

    private func blockItems() -> [BlockItem] {
        let hasConv = conversationCount > 0
        let totalBlocks = schedules.count + (hasConv ? 1 : 0)
        let maxVis = visibleMaxBlocks

        guard totalBlocks > 0 || (showThumbnails && !photoDataList.isEmpty) else { return [] }

        var r: [BlockItem] = []

        if totalBlocks <= maxVis {
            r = schedules.map { sched in
                let textNotes = sched.notes.filter { $0.imageData == nil }.count
                let photoNotes = sched.notes.filter { $0.imageData != nil }.count
                return BlockItem(kind: .schedule(title: sched.title, noteCount: textNotes, photoCount: photoNotes))
            }
            if hasConv { r.append(BlockItem(kind: .conversation(conversationCount))) }
        } else {
            let schedSlots = maxVis - 1
            r = schedules.prefix(schedSlots).map { sched in
                let textNotes = sched.notes.filter { $0.imageData == nil }.count
                let photoNotes = sched.notes.filter { $0.imageData != nil }.count
                return BlockItem(kind: .schedule(title: sched.title, noteCount: textNotes, photoCount: photoNotes))
            }
            let schedExtra = schedules.count - schedSlots
            r.append(BlockItem(kind: .overflow(schedExtra: schedExtra, convCount: hasConv ? conversationCount : 0)))
        }

        let photoSlots = 3
        if showThumbnails && !photoDataList.isEmpty && r.count + photoSlots <= maxVis {
            if let first = photoDataList.first {
                r.append(BlockItem(kind: .photo(first)))
            }
        }

        return r
    }

    private var photoDataList: [Data] {
        schedules.flatMap { $0.notes }.compactMap { $0.imageData }
    }

    private var a11yLabel: String {
        let d = cal.component(.day, from: date)
        let parts = [
            schedules.isEmpty ? nil : "\(schedules.count)개 일정",
            conversationCount > 0 ? "\(conversationCount)개 대화" : nil,
        ].compactMap { $0 }
        return parts.isEmpty ? "\(d)일" : "\(d)일, \(parts.joined(separator: ", "))"
    }
}
