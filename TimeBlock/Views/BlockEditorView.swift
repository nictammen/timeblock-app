import SwiftUI
import SwiftData

struct BlockEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    private let existing: Block?

    @State private var title: String
    @State private var day: Date
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var recurrence: Recurrence
    @State private var importance: Int
    @State private var alarmEnabled: Bool
    @State private var snoozeMinutes: Int
    @State private var showAuthDeniedAlert = false

    private static let snoozeOptions = [10, 15, 30, 60]

    init(block: Block?) {
        existing = block
        let defaultStart = Self.nextHour()
        _title = State(initialValue: block?.title ?? "")
        _day = State(initialValue: block?.start ?? defaultStart)
        _startTime = State(initialValue: block?.start ?? defaultStart)
        _endTime = State(initialValue: block?.end ?? defaultStart.addingTimeInterval(3600))
        _recurrence = State(initialValue: block?.recurrence ?? .none)
        _importance = State(initialValue: block?.importance ?? 3)
        _alarmEnabled = State(initialValue: block?.alarmEnabled ?? true)
        _snoozeMinutes = State(initialValue: block?.snoozeMinutes ?? 15)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("What are you going to do?", text: $title)
                }
                Section {
                    DatePicker("Date", selection: $day, displayedComponents: .date)
                    DatePicker("Starts", selection: $startTime, displayedComponents: .hourAndMinute)
                    DatePicker("Ends", selection: $endTime, displayedComponents: .hourAndMinute)
                    Picker("Repeats", selection: $recurrence) {
                        ForEach(Recurrence.allCases) { recurrence in
                            Text(recurrence.label).tag(recurrence)
                        }
                    }
                }
                Section("Importance") {
                    Picker("Importance", selection: $importance) {
                        ForEach(1...5, id: \.self) { level in
                            Text("\(level)").tag(level)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    Toggle("Alarm", isOn: $alarmEnabled)
                    if alarmEnabled {
                        Picker("Snooze duration", selection: $snoozeMinutes) {
                            ForEach(Self.snoozeOptions, id: \.self) { minutes in
                                Text("\(minutes) min").tag(minutes)
                            }
                        }
                    }
                } footer: {
                    if alarmEnabled {
                        Text("The alarm fires at the start time. Snooze keeps it on your plate; Stop records a conscious decision.")
                    }
                }
            }
            .navigationTitle(existing == nil ? "New Block" : "Edit Block")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                }
            }
            .alert("Alarms not allowed", isPresented: $showAuthDeniedAlert) {
                Button("OK") { dismiss() }
            } message: {
                Text("The block was saved without an alarm. Allow alarms for TimeBlock in Settings to get real alarms.")
            }
        }
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty && combinedEnd > combinedStart
    }

    private var combinedStart: Date { combine(day: day, time: startTime) }
    private var combinedEnd: Date { combine(day: day, time: endTime) }

    private func combine(day: Date, time: Date) -> Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.hour, .minute], from: time)
        return calendar.date(
            bySettingHour: components.hour ?? 0,
            minute: components.minute ?? 0,
            second: 0,
            of: day
        ) ?? day
    }

    private static func nextHour() -> Date {
        let calendar = Calendar.current
        let next = calendar.date(byAdding: .hour, value: 1, to: .now) ?? .now
        var components = calendar.dateComponents([.year, .month, .day, .hour], from: next)
        components.minute = 0
        return calendar.date(from: components) ?? next
    }

    private func save() {
        let block: Block
        if let existing {
            block = existing
            block.title = title.trimmingCharacters(in: .whitespaces)
            block.start = combinedStart
            block.end = combinedEnd
            block.recurrence = recurrence
            block.importance = importance
            block.alarmEnabled = alarmEnabled
            block.snoozeMinutes = snoozeMinutes
        } else {
            block = Block(
                title: title.trimmingCharacters(in: .whitespaces),
                start: combinedStart,
                end: combinedEnd,
                recurrence: recurrence,
                importance: importance,
                alarmEnabled: alarmEnabled,
                snoozeMinutes: snoozeMinutes
            )
            context.insert(block)
        }
        try? context.save()

        Task {
            if block.alarmEnabled {
                if await AlarmService.shared.ensureAuthorized() {
                    try? await AlarmService.shared.scheduleAlarm(for: block)
                    dismiss()
                } else {
                    block.alarmEnabled = false
                    try? context.save()
                    showAuthDeniedAlert = true
                }
            } else {
                AlarmService.shared.cancelAlarm(for: block.id)
                dismiss()
            }
        }
    }
}
