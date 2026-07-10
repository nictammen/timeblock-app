import SwiftUI
import SwiftData

/// Day timeline: today plus the next six days, then any one-off blocks
/// beyond that horizon.
struct ScheduleView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Block.start) private var blocks: [Block]

    @State private var editingBlock: Block?
    @State private var creatingNew = false

    private var calendar: Calendar { .current }

    private var days: [Date] {
        let today = calendar.startOfDay(for: .now)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }

    private var laterBlocks: [Block] {
        guard let horizon = days.last,
              let cutoff = calendar.date(byAdding: .day, value: 1, to: horizon)
        else { return [] }
        return blocks.filter { $0.recurrence == .none && $0.start >= cutoff }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(days, id: \.self) { day in
                    daySection(day)
                }
                if !laterBlocks.isEmpty {
                    Section("Later") {
                        ForEach(laterBlocks) { block in
                            row(for: block, day: calendar.startOfDay(for: block.start))
                        }
                    }
                }
            }
            .navigationTitle("Schedule")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        creatingNew = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $creatingNew) {
                BlockEditorView(block: nil)
            }
            .sheet(item: $editingBlock) { block in
                BlockEditorView(block: block)
            }
        }
    }

    @ViewBuilder
    private func daySection(_ day: Date) -> some View {
        let dayBlocks = blocks
            .filter { $0.occursOn(day: day) }
            .sorted { $0.startTime(on: day) < $1.startTime(on: day) }
        if !dayBlocks.isEmpty || calendar.isDateInToday(day) {
            Section(dayLabel(day)) {
                if dayBlocks.isEmpty {
                    Text("Nothing scheduled")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(dayBlocks) { block in
                        row(for: block, day: day)
                    }
                }
            }
        }
    }

    private func row(for block: Block, day: Date) -> some View {
        BlockRow(block: block, day: day)
            .contentShape(Rectangle())
            .onTapGesture { editingBlock = block }
            .swipeActions {
                Button(role: .destructive) {
                    delete(block)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
    }

    private func delete(_ block: Block) {
        AlarmService.shared.cancelAlarm(for: block.id)
        context.delete(block)
        try? context.save()
    }

    private func dayLabel(_ day: Date) -> String {
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInTomorrow(day) { return "Tomorrow" }
        return day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
    }
}

struct BlockRow: View {
    let block: Block
    let day: Date

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .trailing, spacing: 2) {
                Text(block.startTime(on: day), style: .time)
                    .monospacedDigit()
                Text(block.endTime(on: day), style: .time)
                    .monospacedDigit()
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(minWidth: 64, alignment: .trailing)

            VStack(alignment: .leading, spacing: 4) {
                Text(block.title)
                HStack(spacing: 8) {
                    ImportanceDots(level: block.importance)
                    if block.recurrence != .none {
                        Text(block.recurrence.label)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if block.alarmEnabled {
                Image(systemName: "bell.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 2)
    }
}

struct ImportanceDots: View {
    let level: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...5, id: \.self) { i in
                Circle()
                    .fill(i <= level ? Color.primary.opacity(0.8) : Color.primary.opacity(0.15))
                    .frame(width: 5, height: 5)
            }
        }
    }
}
