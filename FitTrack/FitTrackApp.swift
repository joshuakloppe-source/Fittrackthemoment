import SwiftUI
import SwiftData

@main
struct FitTrackApp: App {
    @StateObject private var health = HealthKitManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(health)
        }
        .modelContainer(for: [TrainingSession.self, ExerciseLog.self, SetLog.self, Exercise.self])
    }
}
