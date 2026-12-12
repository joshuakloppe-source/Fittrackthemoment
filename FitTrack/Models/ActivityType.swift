import Foundation

/// Art einer Trainingseinheit. Neue Sportarten einfach hier ergänzen.
enum ActivityType: String, CaseIterable, Identifiable, Codable, Hashable {
    case strength, football, running, cycling, swimming, hiking, other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .strength: "Gym / Kraft"
        case .football: "Fußball"
        case .running: "Joggen"
        case .cycling: "Radfahren"
        case .swimming: "Schwimmen"
        case .hiking: "Wandern / Gehen"
        case .other: "Sonstiges"
        }
    }

    var symbol: String {
        switch self {
        case .strength: "dumbbell.fill"
        case .football: "soccerball"
        case .running: "figure.run"
        case .cycling: "figure.outdoor.cycle"
        case .swimming: "figure.pool.swim"
        case .hiking: "figure.hiking"
        case .other: "star.fill"
        }
    }

    /// Ob Distanz sinnvoll ist (km-Feld wird angezeigt).
    var tracksDistance: Bool {
        [.running, .cycling, .swimming, .hiking, .football].contains(self)
    }

    /// Ob Übungen mit Sätzen/Wiederholungen erfasst werden können
    /// (z. B. Athletik-Block beim Fußballtraining).
    var supportsExercises: Bool {
        [.strength, .football, .other].contains(self)
    }
}
