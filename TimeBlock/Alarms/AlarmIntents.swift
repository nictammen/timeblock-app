import AppIntents
import AlarmKit
import Foundation
import SwiftData

/// The two intents below run in the app's process when the user presses a
/// button on the full-screen alarm. Each records an AlarmResponse — the data
/// feed the whole product is built on — and then tells AlarmKit what to do.

@MainActor
enum ResponseRecorder {
    static func record(blockID: UUID, blockTitle: String, action: ResponseAction) {
        let context = Persistence.container.mainContext
        context.insert(AlarmResponse(blockID: blockID, blockTitle: blockTitle, action: action))
        try? context.save()
    }
}

struct StopAlarmIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Stop Alarm"
    static let isDiscoverable = false

    @Parameter(title: "Block ID")
    var blockID: String
    @Parameter(title: "Block Title")
    var blockTitle: String

    init() {}

    init(blockID: String, blockTitle: String) {
        self.blockID = blockID
        self.blockTitle = blockTitle
    }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: blockID) {
            await ResponseRecorder.record(blockID: id, blockTitle: blockTitle, action: .stopped)
            try? AlarmManager.shared.stop(id: id)
        }
        return .result()
    }
}

struct SnoozeAlarmIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Snooze Alarm"
    static let isDiscoverable = false

    @Parameter(title: "Block ID")
    var blockID: String
    @Parameter(title: "Block Title")
    var blockTitle: String

    init() {}

    init(blockID: String, blockTitle: String) {
        self.blockID = blockID
        self.blockTitle = blockTitle
    }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: blockID) {
            await ResponseRecorder.record(blockID: id, blockTitle: blockTitle, action: .snoozed)
            // Restart the post-alert countdown (the custom snooze duration).
            try? AlarmManager.shared.countdown(id: id)
        }
        return .result()
    }
}
