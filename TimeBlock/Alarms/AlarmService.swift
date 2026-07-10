import AlarmKit
import SwiftUI

/// Metadata attached to every scheduled alarm so the alert (and any future
/// Live Activity) knows which block it belongs to.
struct BlockAlarmMetadata: AlarmMetadata {
    let blockID: UUID
    let title: String
}

/// Thin wrapper around AlarmKit. One alarm per block, keyed by the block's
/// UUID, so cancel/reschedule is trivial.
@MainActor
final class AlarmService {
    static let shared = AlarmService()
    private let manager = AlarmManager.shared

    private init() {}

    /// Returns true if we are (or just became) authorized to fire alarms.
    func ensureAuthorized() async -> Bool {
        switch manager.authorizationState {
        case .authorized:
            return true
        case .notDetermined:
            let state = try? await manager.requestAuthorization()
            return state == .authorized
        case .denied:
            return false
        @unknown default:
            return false
        }
    }

    /// Cancels any existing alarm for the block, then schedules a fresh one
    /// (repeating for recurring blocks — the system handles re-arming).
    func scheduleAlarm(for block: Block) async throws {
        try? manager.cancel(id: block.id)
        guard block.alarmEnabled else { return }
        // A one-off block whose start already passed has nothing to schedule.
        if block.recurrence == .none && block.start <= .now { return }

        let stopButton = AlarmButton(
            text: "Stop",
            textColor: .white,
            systemImageName: "checkmark.circle"
        )
        let snoozeButton = AlarmButton(
            text: "Snooze",
            textColor: .white,
            systemImageName: "moon.zzz"
        )
        let alert = AlarmPresentation.Alert(
            title: LocalizedStringResource(stringLiteral: block.title),
            stopButton: stopButton,
            secondaryButton: snoozeButton,
            secondaryButtonBehavior: .countdown
        )
        let countdown = AlarmPresentation.Countdown(
            title: LocalizedStringResource(stringLiteral: "Snoozed: \(block.title)")
        )
        let attributes = AlarmAttributes(
            presentation: AlarmPresentation(alert: alert, countdown: countdown),
            metadata: BlockAlarmMetadata(blockID: block.id, title: block.title),
            tintColor: .orange
        )
        let configuration = AlarmManager.AlarmConfiguration(
            countdownDuration: .init(
                preAlert: nil,
                postAlert: TimeInterval(block.snoozeMinutes * 60)
            ),
            schedule: schedule(for: block),
            attributes: attributes,
            stopIntent: StopAlarmIntent(blockID: block.id.uuidString, blockTitle: block.title),
            secondaryIntent: SnoozeAlarmIntent(blockID: block.id.uuidString, blockTitle: block.title)
        )

        _ = try await manager.schedule(id: block.id, configuration: configuration)
    }

    func cancelAlarm(for blockID: UUID) {
        try? manager.cancel(id: blockID)
    }

    // MARK: - Schedule mapping

    private func schedule(for block: Block) -> Alarm.Schedule {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.hour, .minute], from: block.start)
        let time = Alarm.Schedule.Relative.Time(
            hour: components.hour ?? 0,
            minute: components.minute ?? 0
        )
        switch block.recurrence {
        case .none:
            return .fixed(block.start)
        case .daily:
            return .relative(.init(time: time, repeats: .weekly([
                .sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday,
            ])))
        case .weekdays:
            return .relative(.init(time: time, repeats: .weekly([
                .monday, .tuesday, .wednesday, .thursday, .friday,
            ])))
        case .weekly:
            let weekday = localeWeekday(from: calendar.component(.weekday, from: block.start))
            return .relative(.init(time: time, repeats: .weekly([weekday])))
        }
    }

    private func localeWeekday(from calendarWeekday: Int) -> Locale.Weekday {
        switch calendarWeekday {
        case 1: .sunday
        case 2: .monday
        case 3: .tuesday
        case 4: .wednesday
        case 5: .thursday
        case 6: .friday
        default: .saturday
        }
    }
}
