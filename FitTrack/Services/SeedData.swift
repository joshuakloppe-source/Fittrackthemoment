import Foundation
import SwiftData

enum SeedData {
    static let defaultExercises: [(String, MuscleGroup, [MuscleGroup])] = [
        ("Bankdrücken", .chest, [.triceps, .shoulders]),
        ("Schrägbankdrücken (KH)", .chest, [.shoulders, .triceps]),
        ("Butterfly", .chest, []),
        ("Dips", .triceps, [.chest, .shoulders]),
        ("Klimmzüge", .back, [.biceps]),
        ("Latzug", .back, [.biceps]),
        ("Rudern (LH)", .back, [.biceps, .forearms]),
        ("Kreuzheben", .back, [.hamstrings, .glutes, .forearms]),
        ("Schulterdrücken", .shoulders, [.triceps]),
        ("Seitheben", .shoulders, []),
        ("Bizepscurls", .biceps, [.forearms]),
        ("Hammercurls", .biceps, [.forearms]),
        ("Trizepsdrücken am Kabel", .triceps, []),
        ("Kniebeugen", .quads, [.glutes, .hamstrings, .core]),
        ("Beinpresse", .quads, [.glutes]),
        ("Ausfallschritte", .quads, [.glutes, .hamstrings]),
        ("Beinstrecker", .quads, []),
        ("Beinbeuger", .hamstrings, []),
        ("Rumänisches Kreuzheben", .hamstrings, [.glutes, .back]),
        ("Hip Thrust", .glutes, [.hamstrings]),
        ("Wadenheben", .calves, []),
        ("Crunches (Kabel)", .core, []),
    ]

    @MainActor
    static func seedIfNeeded(_ context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<Exercise>())) ?? 0
        guard count == 0 else { return }
        for (name, primary, secondary) in defaultExercises {
            context.insert(Exercise(name: name, primary: primary, secondary: secondary))
        }
    }
}
