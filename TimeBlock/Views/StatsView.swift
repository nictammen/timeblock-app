import SwiftUI
import SwiftData

/// The mirror. Per block title: how many times it came due, how many days
/// got a conscious Stop, how many snoozes in between. No judgment, no
/// streaks — just the record.
struct StatsView: View {
    @Query private var blocks: [Block]
    @Query private var responses: [AlarmResponse]

    private struct TitleStat: Identifiable {
        var id: String { title }
        let title: String
        var scheduled = 0
        var completedDays: Set<Date> = []
        var snoozes = 0

        var completed: Int { completedDays.count }
        var rate: Double {
            scheduled > 0 ? min(1, Double(completed) / Double(scheduled)) : 0
        }
    }

    private var stats: [TitleStat] {
        let calendar = Calendar.current
        var byTitle: [String: TitleStat] = [:]
        for block in blocks where block.alarmEnabled {
            let scheduled = block.scheduledCount()
            guard scheduled > 0 else { continue }
            byTitle[block.title, default: TitleStat(title: block.title)].scheduled += scheduled
        }
        for response in responses {
            guard byTitle[response.blockTitle] != nil else { continue }
            switch response.action {
            case .stopped:
                byTitle[response.blockTitle]?.completedDays
                    .insert(calendar.startOfDay(for: response.respondedAt))
            case .snoozed:
                byTitle[response.blockTitle]?.snoozes += 1
            }
        }
        return byTitle.values.sorted { $0.scheduled > $1.scheduled }
    }

    var body: some View {
        NavigationStack {
            Group {
                if stats.isEmpty {
                    ContentUnavailableView(
                        "No record yet",
                        systemImage: "chart.bar",
                        description: Text("Stats appear once alarms start firing and you respond.")
                    )
                } else {
                    List(stats) { stat in
                        statRow(stat)
                    }
                }
            }
            .navigationTitle("Stats")
        }
    }

    private func statRow(_ stat: TitleStat) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(stat.title)
                    .font(.headline)
                Spacer()
                Text(stat.rate.formatted(.percent.precision(.fractionLength(0))))
                    .font(.headline)
                    .monospacedDigit()
            }
            ProgressView(value: stat.rate)
                .tint(.primary)
            Text("\(stat.completed) of \(stat.scheduled) alarms acted on · \(stat.snoozes) snoozes")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
