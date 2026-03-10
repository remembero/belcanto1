 import SwiftUI
import SwiftData

struct MonthlyView: View {
    var calendarBook: CalendarBook?
    var onSelectDate: (Date) -> Void = { _ in }
    var onOpenChat: () -> Void = {}
    var onOpenSettings: () -> Void = {}
    var onOpenArchive: (ArchiveMode) -> Void = { _ in }
    var onSwipePage: (Int) -> Void = { _ in }
    var onAddSchedule: (Date) -> Void = { _ in }

    @AppStorage("calendarStartDayOfWeek") private var startDayOfWeek: Int = 0
    @AppStorage("fontSizeOffset") private var fontSizeOffset: Int = 0
    @AppStorage("sundayColorIndex") private var sundayColorIndex: Int = 1
    @AppStorage("saturdayColorIndex") private var saturdayColorIndex: Int = 2
    @AppStorage("showPhotoThumbnails") private var showPhotoThumbnails: Bool = false
    @Query private var allDayEntries: [DayEntry]

    private var relevantEntries: [DayEntry] {
        if let book = calendarBook {
            return allDayEntries.filter { $0.calendarBook?.id == book.id }
        }
        return allDayEntries.filter { $0.calendarBook == nil }
    }

    @State private var displayedMonth = Date()
    @State private var dragOffset: CGFloat = 0
    @State private var passedThreshold = false
    @State private var hapticTick = false
    @State private var isTransitioning = false
    @State private var lockedAxis: Axis?
    @State private var longPressCell: LongPressInfo?

    private let cal = Calendar.current
    private let cols = 7
    private let rows = 6
    private let allWeekdays = ["일", "월", "화", "수", "목", "금", "토"]
    private let inset: CGFloat = 6
    private let blockH: CGFloat = 16
    private let blockGap: CGFloat = 2

    var body: some View {
        VStack(spacing: 0) {
            headerRow
            GeometryReader { geo in
                calendarBody(geo: geo)
            }
        }
        .background(Color(.systemBackground))
        .overlay {
            if let info = longPressCell {
                longPressOverlay(info: info)
            }
        }
    }

    private var headerRow: some View {
        HStack {
            HStack(spacing: 6) {
                Text(monthString).font(.system(size: CGFloat(16 + fontSizeOffset), weight: .semibold, design: .rounded))
                if let book = calendarBook, !book.title.isEmpty {
                    Text(book.title)
                        .font(.system(size: CGFloat(16 + fontSizeOffset), weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            HStack(spacing: 16) {
                Button { onOpenChat() } label: {
                    Image(systemName: "bubble.left")
                }
                Button { onOpenSettings() } label: { Image(systemName: "gearshape") }
                Menu {
                    Button("오늘의 주제") { onOpenArchive(.day(Date())) }
                    Button("이 주의 주제") { onOpenArchive(.week(Date())) }
                    Button("이 달의 주제") { onOpenArchive(.month(Date())) }
                } label: { Image(systemName: "list.bullet.rectangle") }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Calendar body

    private func calendarBody(geo: GeometryProxy) -> some View {
        let headerH: CGFloat = 22
        let gridHeight = max(0, geo.size.height - headerH)
        let cellH = max(0, gridHeight / CGFloat(rows))
        let cellW = max(0, geo.size.width / CGFloat(cols))
        let currentGrid = buildGrid(for: displayedMonth)
        let prevGrid = buildGrid(for: cal.date(byAdding: .month, value: -1, to: displayedMonth) ?? displayedMonth)
        let nextGrid = buildGrid(for: cal.date(byAdding: .month, value: 1, to: displayedMonth) ?? displayedMonth)
        let prevOverlapH = CGFloat(gridOverlapRows(upper: prevGrid, lower: currentGrid)) * cellH
        let nextOverlapH = CGFloat(gridOverlapRows(upper: currentGrid, lower: nextGrid)) * cellH

        return VStack(spacing: 0) {
            weekdayRow(cellW: cellW, headerH: headerH)

            ZStack {
                if dragOffset > 0 {
                    monthGridView(grid: prevGrid, width: geo.size.width, cellW: cellW, cellH: cellH, gridHeight: gridHeight)
                        .offset(y: -(gridHeight - prevOverlapH) + dragOffset)
                }

                if dragOffset < 0 {
                    monthGridView(grid: nextGrid, width: geo.size.width, cellW: cellW, cellH: cellH, gridHeight: gridHeight)
                        .offset(y: (gridHeight - nextOverlapH) + dragOffset)
                }

                monthGridView(grid: currentGrid, width: geo.size.width, cellW: cellW, cellH: cellH, gridHeight: gridHeight)
                    .offset(y: dragOffset)
            }
            .frame(height: gridHeight)
            .clipped()
            .contentShape(Rectangle())
            .gesture(monthDragGesture(gridHeight: gridHeight, cellH: cellH))
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: hapticTick)
        }
    }

    // MARK: - Swipe gesture

    private func monthDragGesture(gridHeight: CGFloat, cellH: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { v in
                guard !isTransitioning else { return }

                if lockedAxis == nil {
                    let dx = abs(v.translation.width)
                    let dy = abs(v.translation.height)
                    guard dx > 8 || dy > 8 else { return }
                    lockedAxis = dy >= dx ? .vertical : .horizontal
                }
                guard lockedAxis == .vertical else { return }

                dragOffset = v.translation.height
                let threshold = gridHeight * 0.3
                let crossed = abs(dragOffset) > threshold
                if crossed != passedThreshold {
                    passedThreshold = crossed
                    hapticTick.toggle()
                }
            }
            .onEnded { v in
                defer { lockedAxis = nil; passedThreshold = false }

                if lockedAxis == .horizontal {
                    let swipeThreshold: CGFloat = 50
                    if v.translation.width < -swipeThreshold || v.velocity.width < -600 {
                        onSwipePage(1)
                    } else if v.translation.width > swipeThreshold || v.velocity.width > 600 {
                        onSwipePage(-1)
                    }
                    return
                }

                guard lockedAxis == .vertical, !isTransitioning, gridHeight > 100 else {
                    if lockedAxis == .vertical {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { dragOffset = 0 }
                    }
                    return
                }

                let threshold = gridHeight * 0.3
                let velocityThreshold: CGFloat = 800

                if dragOffset < -threshold || (dragOffset < 0 && v.velocity.height < -velocityThreshold) {
                    let currentGrid = buildGrid(for: displayedMonth)
                    let nextMonth = cal.date(byAdding: .month, value: 1, to: displayedMonth) ?? displayedMonth
                    let nextGrid = buildGrid(for: nextMonth)
                    let overlapH = CGFloat(gridOverlapRows(upper: currentGrid, lower: nextGrid)) * cellH
                    commitMonthChange(by: 1, targetOffset: -(gridHeight - overlapH))
                } else if dragOffset > threshold || (dragOffset > 0 && v.velocity.height > velocityThreshold) {
                    let currentGrid = buildGrid(for: displayedMonth)
                    let prevMonth = cal.date(byAdding: .month, value: -1, to: displayedMonth) ?? displayedMonth
                    let prevGrid = buildGrid(for: prevMonth)
                    let overlapH = CGFloat(gridOverlapRows(upper: prevGrid, lower: currentGrid)) * cellH
                    commitMonthChange(by: -1, targetOffset: gridHeight - overlapH)
                } else {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                        dragOffset = 0
                    }
                }
            }
    }

    private func commitMonthChange(by value: Int, targetOffset: CGFloat) {
        let target = cal.date(byAdding: .month, value: value, to: displayedMonth) ?? displayedMonth
        isTransitioning = true
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            dragOffset = targetOffset
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            var t = Transaction(animation: nil)
            t.disablesAnimations = true
            withTransaction(t) {
                displayedMonth = target
                dragOffset = 0
            }
            isTransitioning = false
        }
    }

    // MARK: - Grid overlap

    private func gridOverlapRows(upper: [CellData], lower: [CellData]) -> Int {
        guard let upperLast = upper.last?.date,
              let lowerFirst = lower.first?.date else { return 0 }
        let days = cal.dateComponents([.day], from: lowerFirst, to: upperLast).day ?? -1
        guard days >= 0 else { return 0 }
        return (days + 1) / 7
    }

    // MARK: - Month grid view

    private func monthGridView(grid: [CellData], width: CGFloat, cellW: CGFloat, cellH: CGFloat, gridHeight: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            monthGridLines(width: width, gridHeight: gridHeight, cellW: cellW, cellH: cellH)

            VStack(spacing: 0) {
                ForEach(0..<rows, id: \.self) { row in
                    rowView(row: row, grid: grid, cellW: cellW, cellH: cellH)
                }
            }
        }
    }

    // MARK: - Row view with multi-day overlay

    private func lanesPerColumn(_ blocks: [MultiDayBlock]) -> [Int] {
        var result = Array(repeating: 0, count: cols)
        for block in blocks {
            for c in block.startCol..<(block.startCol + block.spanCols) {
                result[c] = max(result[c], block.lane + 1)
            }
        }
        return result
    }

    private func rowView(row: Int, grid: [CellData], cellW: CGFloat, cellH: CGFloat) -> some View {
        let rowCells = (0..<cols).map { grid[row * cols + $0] }
        let mdBlocks = multiDayBlocks(for: rowCells)
        let colLanes = lanesPerColumn(mdBlocks)

        return HStack(spacing: 0) {
            ForEach(0..<cols, id: \.self) { col in
                let item = rowCells[col]
                DayCellView(
                    date: item.date,
                    schedules: singleDaySchedules(for: item.date),
                    conversationCount: conversationCount(for: item.date),
                    isCurrentMonth: item.isCurrentMonth,
                    isToday: cal.isDateInToday(item.date),
                    inset: inset,
                    fontOffset: fontSizeOffset,
                    multiDayLanes: colLanes[col],
                    weekdayColor: weekdayColor(for: col),
                    showThumbnails: showPhotoThumbnails,
                    onTap: { onSelectDate(item.date) },
                    onLongPress: {
                        longPressCell = LongPressInfo(date: item.date, row: row, col: col)
                    }
                )
                .frame(width: cellW, height: cellH)
            }
        }
        .overlay(alignment: .topLeading) {
            multiDayOverlay(blocks: mdBlocks, cellW: cellW)
        }
    }

    // MARK: - Multi-day block computation

    private struct MultiDayBlock: Identifiable {
        let id: UUID
        let title: String
        let startCol: Int
        let spanCols: Int
        let lane: Int
        let continuesToNextRow: Bool
        let hasCurrentMonthDay: Bool
    }

    private func multiDayBlocks(for rowCells: [CellData]) -> [MultiDayBlock] {
        let rowDates = rowCells.map { cal.startOfDay(for: $0.date) }
        guard let rowStart = rowDates.first, let rowEnd = rowDates.last else { return [] }

        let allScheds = relevantEntries.flatMap { $0.schedules }
        let overlapping = allScheds
            .filter { $0.isMultiDay }
            .filter { sched in
                let s = cal.startOfDay(for: sched.time)
                let e = cal.startOfDay(for: sched.effectiveEndTime)
                return s <= rowEnd && e >= rowStart
            }
            .sorted {
                if $0.time != $1.time { return $0.time < $1.time }
                return $0.effectiveEndTime > $1.effectiveEndTime
            }

        var lanes: [[Bool]] = []
        var blocks: [MultiDayBlock] = []

        for sched in overlapping {
            let s = cal.startOfDay(for: sched.time)
            let e = cal.startOfDay(for: sched.effectiveEndTime)

            let startDiff = max(0, cal.dateComponents([.day], from: rowStart, to: s).day ?? 0)
            let endDiff = min(6, cal.dateComponents([.day], from: rowStart, to: e).day ?? 6)
            guard startDiff <= endDiff else { continue }

            var lane = 0
            while true {
                if lane >= lanes.count { lanes.append(Array(repeating: false, count: 7)) }
                if (startDiff...endDiff).allSatisfy({ !lanes[lane][$0] }) { break }
                lane += 1
            }
            for c in startDiff...endDiff { lanes[lane][c] = true }

            let hasCurrentMonth = (startDiff...endDiff).contains { rowCells[$0].isCurrentMonth }

            blocks.append(MultiDayBlock(
                id: sched.id,
                title: sched.title,
                startCol: startDiff,
                spanCols: endDiff - startDiff + 1,
                lane: lane,
                continuesToNextRow: e > rowEnd,
                hasCurrentMonthDay: hasCurrentMonth
            ))
        }

        return blocks
    }

    // MARK: - Multi-day overlay rendering

    private func multiDayOverlay(blocks: [MultiDayBlock], cellW: CGFloat) -> some View {
        let dayNumH = CGFloat(12 + fontSizeOffset) + 6
        let topPad: CGFloat = 4
        let vSpacing: CGFloat = 2

        return ZStack(alignment: .topLeading) {
            ForEach(blocks) { block in
                multiDayBlockView(block, cellW: cellW, topOffset: topPad + dayNumH + vSpacing)
            }
        }
        .allowsHitTesting(false)
    }

    private func multiDayBlockView(_ block: MultiDayBlock, cellW: CGFloat, topOffset: CGFloat) -> some View {
        let y = topOffset + CGFloat(block.lane) * (blockH + blockGap)
        let x = CGFloat(block.startCol) * cellW
        let trailing: CGFloat = block.continuesToNextRow ? 0 : inset
        let w = max(0, CGFloat(block.spanCols) * cellW - trailing)

        return RoundedRectangle(cornerRadius: 3)
            .fill(Color.accentColor.opacity(0.85))
            .frame(width: w, height: blockH)
            .overlay(alignment: .leading) {
                Text(block.title)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .font(.system(size: CGFloat(10 + fontSizeOffset), weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4)
            }
            .clipped()
            .opacity(block.hasCurrentMonthDay ? 1 : 0.4)
            .offset(x: x, y: y)
    }

    // MARK: - Weekday header

    private var orderedWeekdays: [String] {
        let s = startDayOfWeek % 7
        return Array(allWeekdays[s...]) + Array(allWeekdays[..<s])
    }

    private func weekdayColor(for col: Int) -> Color? {
        let weekdayIdx = (startDayOfWeek + col) % 7
        if weekdayIdx == 0 { return SettingsView.weekdayColor(for: sundayColorIndex) }
        if weekdayIdx == 6 { return SettingsView.weekdayColor(for: saturdayColorIndex) }
        return nil
    }

    private func weekdayRow(cellW: CGFloat, headerH: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(orderedWeekdays.enumerated()), id: \.offset) { col, sym in
                Text(sym)
                    .font(.system(size: CGFloat(11 + fontSizeOffset), weight: .medium, design: .rounded))
                    .foregroundStyle(weekdayColor(for: col) ?? .secondary)
                    .padding(.leading, inset)
                    .frame(width: cellW, height: headerH, alignment: .leading)
            }
        }
    }

    // MARK: - Grid lines

    private func monthGridLines(width: CGFloat, gridHeight: CGFloat, cellW: CGFloat, cellH: CGFloat) -> some View {
        Path { p in
            for r in 0...rows {
                let y = CGFloat(r) * cellH
                p.move(to: CGPoint(x: 0, y: y))
                p.addLine(to: CGPoint(x: width, y: y))
            }
            for c in 0...cols {
                let x = CGFloat(c) * cellW
                p.move(to: CGPoint(x: x, y: 0))
                p.addLine(to: CGPoint(x: x, y: gridHeight))
            }
        }
        .stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
        .allowsHitTesting(false)
    }

    // MARK: - Grid data

    private struct CellData {
        let date: Date
        let isCurrentMonth: Bool
    }

    private func buildGrid(for month: Date) -> [CellData] {
        let comps = cal.dateComponents([.year, .month], from: month)
        guard let monthStart = cal.date(from: comps) else { return [] }

        let firstWeekday = cal.component(.weekday, from: monthStart)
        let target = (startDayOfWeek % 7) + 1
        let leading = (firstWeekday - target + 7) % 7

        guard let gridStart = cal.date(byAdding: .day, value: -leading, to: monthStart) else { return [] }

        return (0..<rows * cols).compactMap { i in
            guard let d = cal.date(byAdding: .day, value: i, to: gridStart) else { return nil }
            return CellData(date: d, isCurrentMonth: cal.isDate(d, equalTo: monthStart, toGranularity: .month))
        }
    }

    // MARK: - Helpers

    private var monthString: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "yyyy년 M월"
        return f.string(from: displayedMonth)
    }

    private func singleDaySchedules(for date: Date) -> [Schedule] {
        let start = cal.startOfDay(for: date)
        guard let entry = relevantEntries.first(where: { $0.date == start }) else { return [] }
        return entry.sortedSchedules.filter { !$0.isMultiDay }
    }

    private func conversationCount(for date: Date) -> Int {
        let start = cal.startOfDay(for: date)
        guard let entry = relevantEntries.first(where: { $0.date == start }) else { return 0 }
        return entry.conversations.count
    }

    // MARK: - Long press preview

    struct LongPressInfo {
        let date: Date
        let row: Int
        let col: Int
    }

    private func longPressOverlay(info: LongPressInfo) -> some View {
        GeometryReader { geo in
            let headerH: CGFloat = 22 + 10 + (CGFloat(16 + fontSizeOffset) + 10)
            let gridHeight = max(0, geo.size.height - headerH)
            let cellW = max(0, geo.size.width / CGFloat(cols))
            let cellH = max(0, gridHeight / CGFloat(rows))
            let originX = CGFloat(info.col) * cellW
            let originY = headerH + CGFloat(info.row) * cellH

            ZStack(alignment: .topLeading) {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture { withAnimation(.easeOut(duration: 0.15)) { longPressCell = nil } }

                Button {
                    longPressCell = nil
                    onAddSchedule(info.date)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: CGFloat(11 + fontSizeOffset), weight: .medium))
                        Text("스케줄 추가")
                            .font(.system(size: CGFloat(11 + fontSizeOffset), weight: .medium, design: .rounded))
                    }
                    .foregroundStyle(Color.accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(.systemBackground))
                            .shadow(color: .black.opacity(0.25), radius: 8, y: 2)
                    )
                }
                .offset(x: originX + 2, y: originY + cellH / 2 - 12)
            }
        }
    }
}

struct IdentifiableDate: Identifiable, Hashable {
    let date: Date
    var id: TimeInterval { date.timeIntervalSince1970 }
}
