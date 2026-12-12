import Foundation

extension VolumeCalculator {
    static func entries(from sessions: [TrainingSession]) -> [VolumeEntry] {
        sessions.flatMap { session in
            session.exerciseLogs.flatMap { log -> [VolumeEntry] in
                guard let exercise = log.exercise else { return [] }
                return log.sets.map {
                    VolumeEntry(primary: exercise.primaryMuscle,
                                secondary: exercise.secondaryMuscles,
                                reps: $0.reps,
                                weightKg: $0.weightKg)
                }
            }
        }
    }
}
