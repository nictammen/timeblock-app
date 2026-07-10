import SwiftUI
import SwiftData

@main
struct TimeBlockApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(Persistence.container)
    }
}
