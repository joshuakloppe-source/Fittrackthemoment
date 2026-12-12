import Foundation

enum MuscleGroup: String, CaseIterable, Identifiable, Codable, Hashable {
    case chest, back, shoulders, biceps, triceps, forearms
    case quads, hamstrings, glutes, calves, core, other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .chest: "Brust"
        case .back: "Rücken"
        case .shoulders: "Schultern"
        case .biceps: "Bizeps"
        case .triceps: "Trizeps"
        case .forearms: "Unterarme"
        case .quads: "Quadrizeps"
        case .hamstrings: "Beinbeuger"
        case .glutes: "Gesäß"
        case .calves: "Waden"
        case .core: "Bauch / Core"
        case .other: "Sonstige"
        }
    }
}
