import SwiftUI
import SwiftData

struct ExerciseLibraryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var showingNew = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(MuscleGroup.allCases) { muscle in
                    let items = exercises.filter { $0.primaryMuscle == muscle }
                    if !items.isEmpty {
                        Section(muscle.displayName) {
                            ForEach(items) { exercise in
                                VStack(alignment: .leading) {
                                    Text(exercise.name)
                                    if !exercise.secondaryMuscles.isEmpty {
                                        Text("Hilfsmuskeln: " + exercise.secondaryMuscles.map(\.displayName).joined(separator: ", "))
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .onDelete { offsets in
                                for index in offsets { context.delete(items[index]) }
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Übungen")
            .toolbar {
                Button("Neue Übung", systemImage: "plus") { showingNew = true }
            }
            .sheet(isPresented: $showingNew) { NewExerciseView() }
        }
    }
}

struct NewExerciseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var primary: MuscleGroup = .chest
    @State private var secondary: Set<MuscleGroup> = []

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                Picker("Hauptmuskel", selection: $primary) {
                    ForEach(MuscleGroup.allCases) { Text($0.displayName).tag($0) }
                }
                Section("Hilfsmuskeln") {
                    ForEach(MuscleGroup.allCases.filter { $0 != primary }) { muscle in
                        Toggle(muscle.displayName, isOn: Binding(
                            get: { secondary.contains(muscle) },
                            set: { if $0 { secondary.insert(muscle) } else { secondary.remove(muscle) } }
                        ))
                    }
                }
            }
            .navigationTitle("Neue Übung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") {
                        let ordered = MuscleGroup.allCases.filter { secondary.contains($0) && $0 != primary }
                        context.insert(Exercise(name: name.trimmingCharacters(in: .whitespaces),
                                                primary: primary, secondary: ordered, isCustom: true))
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
