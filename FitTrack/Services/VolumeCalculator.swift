import Foundation

/// Ein einzelner Satz, reduziert auf das, was für die Volumenberechnung zählt.
struct VolumeEntry {
    let primary: MuscleGroup
    let secondary: [MuscleGroup]
    let reps: Int
    let weightKg: Double
}

struct MuscleVolume: Identifiable, Equatable {
    let muscle: MuscleGroup
    let volume: Double
    var id: MuscleGroup { muscle }
}

enum VolumeCalculator {
    /// Volumen pro Muskelgruppe: Summe aus (Wiederholungen × kg).
    /// - Parameter secondaryFactor: Anteil, der zusätzlich den Hilfsmuskeln
    ///   gutgeschrieben wird (0 = nur Hauptmuskel, 0.5 = 50 %).
    static func volumeByMuscle(_ entries: [VolumeEntry], secondaryFactor: Double = 0) -> [MuscleGroup: Double] {
        var result: [MuscleGroup: Double] = [:]
        for entry in entries {
            let volume = Double(entry.reps) * entry.weightKg
            guard volume > 0 else { continue }
            result[entry.primary, default: 0] += volume
            guard secondaryFactor > 0 else { continue }
            for muscle in Set(entry.secondary) where muscle != entry.primary {
                result[muscle, default: 0] += volume * secondaryFactor
            }
        }
        return result
    }

    /// Wie `volumeByMuscle`, aber absteigend sortiert für Diagramme/Listen.
    static func ranked(_ entries: [VolumeEntry], secondaryFactor: Double = 0) -> [MuscleVolume] {
        volumeByMuscle(entries, secondaryFactor: secondaryFactor)
            .map { MuscleVolume(muscle: $0.key, volume: $0.value) }
            .sorted { $0.volume > $1.volume }
    }
}
