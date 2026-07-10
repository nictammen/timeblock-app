import Foundation
import SwiftData

/// Single shared container so the app UI and the alarm App Intents
/// (which run in the app process) write to the same store.
enum Persistence {
    static let container: ModelContainer = {
        do {
            return try ModelContainer(for: Block.self, AlarmResponse.self)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }()
}
