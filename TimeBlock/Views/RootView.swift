import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            ScheduleView()
                .tabItem { Label("Schedule", systemImage: "calendar.day.timeline.left") }
            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar") }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(Persistence.container)
        .preferredColorScheme(.dark)
}
