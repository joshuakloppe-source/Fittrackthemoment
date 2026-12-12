import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var context

    var body: some View {
        TabView {
            SessionListView()
                .tabItem { Label("Training", systemImage: "list.bullet") }
                .themedTab()
            VolumeView()
                .tabItem { Label("Volumen", systemImage: "chart.bar.xaxis") }
                .themedTab()
            HealthImportView()
                .tabItem { Label("Watch", systemImage: "applewatch") }
                .themedTab()
            ExerciseLibraryView()
                .tabItem { Label("Übungen", systemImage: "dumbbell") }
                .themedTab()
        }
        .tint(Theme.strength)
        .preferredColorScheme(.dark)
        .task { SeedData.seedIfNeeded(context) }
    }
}

private extension View {
    func themedTab() -> some View {
        toolbarBackground(Theme.tabBar, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
    }
}
