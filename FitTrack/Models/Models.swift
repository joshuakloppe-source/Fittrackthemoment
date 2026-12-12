import Foundation
import SwiftData

@Model
final class Exercise {
    var name: String
    var primaryMuscleRaw: String
    var secondaryMusclesRaw: [String]
    var isCustom: Bool

    @Relationship(deleteRule: .nullify, inverse: \ExerciseLog.exercise)
    var logs: [ExerciseLog] = []

    init(name: String, primary: MuscleGroup, secondary: [MuscleGroup] = [], isCustom: Bool = false) {
        self.name = name
        self.primaryMuscleRaw = primary.rawValue
        self.secondaryMusclesRaw = secondary.map(\.rawValue)
        self.isCustom = isCustom
    }

    var primaryMuscle: MuscleGroup {
        get { MuscleGroup(rawValue: primaryMuscleRaw) ?? .other }
        set { primaryMuscleRaw = newValue.rawValue }
    }

    var secondaryMuscles: [MuscleGroup] {
        get { secondaryMusclesRaw.compactMap(MuscleGroup.init(rawValue:)) }
        set { secondaryMusclesRaw = newValue.map(\.rawValue) }
    }
}

@Model
final class TrainingSession {
    var date: Date
    var activityRaw: String
    var title: String
    var notes: String
    var durationSeconds: Double
    var distanceMeters: Double?
    var activeCalories: Double?
    var averageHeartRate: Double?
    /// UUID des HKWorkout, falls aus Apple Health / Apple Watch importiert.
    var healthKitID: UUID?

    // Cardio-Details (beim Import aus Apple Health berechnet)
    var elevationGainMeters: Double?
    /// Dauer jedes vollen Kilometers in Sekunden
    var splitSeconds: [Double] = []
    /// Rest-Strecke nach dem letzten vollen Kilometer (z. B. 200 m) und ihre Dauer
    var partialSplitMeters: Double = 0
    var partialSplitSeconds: Double = 0
    /// Sekunden in Herzfrequenz-Zone 1–5
    var zoneSeconds: [Double] = []
    /// GPS-Route (ausgedünnt)
    var routeLatitudes: [Double] = []
    var routeLongitudes: [Double] = []

    @Relationship(deleteRule: .cascade, inverse: \ExerciseLog.session)
    var exerciseLogs: [ExerciseLog] = []

    init(activity: ActivityType, date: Date = .now) {
        self.date = date
        self.activityRaw = activity.rawValue
        self.title = ""
        self.notes = ""
        self.durationSeconds = 0
    }

    var activity: ActivityType {
        get { ActivityType(rawValue: activityRaw) ?? .other }
        set { activityRaw = newValue.rawValue }
    }

    var displayTitle: String { title.isEmpty ? activity.displayName : title }

    var sortedLogs: [ExerciseLog] { exerciseLogs.sorted { $0.order < $1.order } }

    var totalVolume: Double { exerciseLogs.reduce(0) { $0 + $1.volume } }

    var durationMinutes: Double {
        get { durationSeconds / 60 }
        set { durationSeconds = max(0, newValue) * 60 }
    }

    var averagePaceSecondsPerKm: Double? {
        guard let meters = distanceMeters, meters > 0, durationSeconds > 0 else { return nil }
        return durationSeconds / (meters / 1000)
    }

    /// Cardio-Einheiten mit Messdaten bekommen den Detail-Screen, alles andere den Editor.
    var showsCardioDetail: Bool {
        activity.isCardio && (healthKitID != nil || (distanceMeters ?? 0) > 0)
    }

    var distanceKm: Double {
        get { (distanceMeters ?? 0) / 1000 }
        set { distanceMeters = newValue > 0 ? newValue * 1000 : nil }
    }
}

@Model
final class ExerciseLog {
    var order: Int
    var exercise: Exercise?
    var session: TrainingSession?

    @Relationship(deleteRule: .cascade, inverse: \SetLog.log)
    var sets: [SetLog] = []

    init(order: Int, exercise: Exercise) {
        self.order = order
        self.exercise = exercise
    }

    var sortedSets: [SetLog] { sets.sorted { $0.order < $1.order } }
    var volume: Double { sets.reduce(0) { $0 + $1.volume } }
}

@Model
final class SetLog {
    var order: Int
    var reps: Int
    var weightKg: Double
    var log: ExerciseLog?

    init(order: Int, reps: Int, weightKg: Double) {
        self.order = order
        self.reps = reps
        self.weightKg = weightKg
    }

    /// Volumen = Wiederholungen × Kilogramm
    var volume: Double { Double(reps) * weightKg }
}
