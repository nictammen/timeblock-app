import Foundation
import SwiftData

enum ResponseAction: String, Codable {
    /// "Still on my plate, ask me again."
    case snoozed
    /// "I consciously chose to do it / skip it."
    case stopped
}

@Model
final class AlarmResponse {
    var id: UUID
    var blockID: UUID
    /// Denormalized so stats survive block edits/deletes and group recurring
    /// intentions by name.
    var blockTitle: String
    var actionRaw: String
    /// Approximated as the moment the button was pressed; the alarm keeps
    /// alerting until acted on, so this is close enough for v1 stats.
    var firedAt: Date
    var respondedAt: Date

    var action: ResponseAction {
        get { ResponseAction(rawValue: actionRaw) ?? .stopped }
        set { actionRaw = newValue.rawValue }
    }

    init(blockID: UUID, blockTitle: String, action: ResponseAction, respondedAt: Date = .now) {
        self.id = UUID()
        self.blockID = blockID
        self.blockTitle = blockTitle
        self.actionRaw = action.rawValue
        self.firedAt = respondedAt
        self.respondedAt = respondedAt
    }
}
