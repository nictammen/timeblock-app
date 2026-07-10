import Foundation
import SwiftData

enum Recurrence: String, Codable, CaseIterable, Identifiable {
    case none
    case daily
    case weekdays
    case weekly

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: "Once"
        case .daily: "Every day"
        case .weekdays: "Weekdays"
        case .weekly: "Weekly"
        }
    }
}

@Model
final class Block {
    @Attribute(.unique) var id: UUID
    var title: String
    /// For recurring blocks, `start` is the first occurrence; its time-of-day
    /// anchors every subsequent occurrence.
    var start: Date
    var end: Date
    var recurrenceRaw: String
    var importance: Int
    var alarmEnabled: Bool
    var snoozeMinutes: Int
    var createdAt: Date

    var recurrence: Recurrence {
        get { Recurrence(rawValue: recurrenceRaw) ?? .none }
        set { recurrenceRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        title: String,
        start: Date,
        end: Date,
        recurrence: Recurrence = .none,
        importance: Int = 3,
        alarmEnabled: Bool = true,
        snoozeMinutes: Int = 15
    ) {
        self.id = id
        self.title = title
        self.start = start
        self.end = end
        self.recurrenceRaw = recurrence.rawValue
        self.importance = importance
        self.alarmEnabled = alarmEnabled
        self.snoozeMinutes = snoozeMinutes
        self.createdAt = .now
    }
}

// MARK: - Occurrence math

extension Block {
    var duration: TimeInterval { end.timeIntervalSince(start) }

    func occursOn(day: Date, calendar: Calendar = .current) -> Bool {
        let firstDay = calendar.startOfDay(for: start)
        let day = calendar.startOfDay(for: day)
        switch recurrence {
        case .none:
            return calendar.isDate(start, inSameDayAs: day)
        case .daily:
            return day >= firstDay
        case .weekdays:
            let weekday = calendar.component(.weekday, from: day)
            return day >= firstDay && (2...6).contains(weekday)
        case .weekly:
            return day >= firstDay
                && calendar.component(.weekday, from: day) == calendar.component(.weekday, from: start)
        }
    }

    func startTime(on day: Date, calendar: Calendar = .current) -> Date {
        let time = calendar.dateComponents([.hour, .minute], from: start)
        return calendar.date(
            bySettingHour: time.hour ?? 0,
            minute: time.minute ?? 0,
            second: 0,
            of: day
        ) ?? day
    }

    func endTime(on day: Date, calendar: Calendar = .current) -> Date {
        startTime(on: day, calendar: calendar).addingTimeInterval(duration)
    }

    /// How many occurrences have come due between the first occurrence and `date`.
    /// This is the denominator of the completion rate.
    func scheduledCount(until date: Date = .now, calendar: Calendar = .current) -> Int {
        guard recurrence != .none else { return start <= date ? 1 : 0 }
        var count = 0
        var day = calendar.startOfDay(for: start)
        let lastDay = calendar.startOfDay(for: date)
        while day <= lastDay {
            if occursOn(day: day, calendar: calendar), startTime(on: day, calendar: calendar) <= date {
                count += 1
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return count
    }
}
