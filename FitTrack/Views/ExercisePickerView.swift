import SwiftUI
import SwiftData

struct ExercisePickerView: View {
    var onPick: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var search = ""
    @State private var showingNew = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(MuscleGroup.allCases) { muscle in
                    let items = filtered.filter { $0.primaryMuscle == muscle }
                    if !items.isEmpty {
                        Section(muscle.displayName) {
                            ForEach(items) { exercise in
                                Button(exercise.name) {
                                    onPick(exercise)
                                    dismiss()
                                }
                                .tint(Theme.text)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .searchable(text: $search, prompt: "Übung suchen")
            .navigationTitle("Übung wählen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Button("Neu", systemImage: "plus") { showingNew = true }
                }
            }
            .sheet(isPresented: $showingNew) { NewExerciseView() }
        }
    }

    private var filtered: [Exercise] {
        search.isEmpty ? exercises : exercises.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }
}
