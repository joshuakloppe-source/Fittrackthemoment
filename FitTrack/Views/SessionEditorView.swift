import SwiftUI
import SwiftData

struct SessionEditorView: View {
    @Bindable var session: TrainingSession
    @Environment(\.modelContext) private var context
    @AppStorage("countSecondaryMuscles") private var countSecondary = false
    @State private var showingPicker = false

    var body: some View {
        Form {
            Section {
                TextField("Titel, z. B. Push Day", text: $session.title)
                    .font(Theme.display(24))
                Picker("Art", selection: $session.activity) {
                    ForEach(ActivityType.allCases) { Label($0.displayName, systemImage: $0.symbol).tag($0) }
                }
                DatePicker("Datum", selection: $session.date)
                numberField("Dauer", unit: "min", value: $session.durationMinutes)
                if session.activity.tracksDistance {
                    numberField("Distanz", unit: "km", value: $session.distanceKm)
                }
            }
            .listRowBackground(Theme.surface)

            if session.activity.supportsExercises || !session.exerciseLogs.isEmpty {
                ForEach(session.sortedLogs) { log in
                    ExerciseLogSection(log: log)
                }
                Section {
                    Button { showingPicker = true } label: {
                        Label("Übung hinzufügen", systemImage: "plus.circle.fill").font(.body.weight(.semibold))
                    }
                }
                .listRowBackground(Theme.surface)

                let volumes = VolumeCalculator.ranked(VolumeCalculator.entries(from: [session]),
                                                      secondaryFactor: countSecondary ? 0.5 : 0)
                if !volumes.isEmpty {
                    Section {
                        VolumeDistribution(volumes: volumes, total: session.totalVolume)
                    }
                    .listRowBackground(Theme.surface)
                }
            }

            Section {
                TextField("Notizen – Gefühl, Platz, Wetter …", text: $session.notes, axis: .vertical)
                    .lineLimit(3...8)
            }
            .listRowBackground(Theme.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .tint(session.activity.accent)
        .navigationTitle(session.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPicker) {
            ExercisePickerView { exercise in
                let log = ExerciseLog(order: (session.exerciseLogs.map(\.order).max() ?? -1) + 1, exercise: exercise)
                log.sets.append(SetLog(order: 0, reps: 10, weightKg: 0))
                session.exerciseLogs.append(log)
            }
        }
    }

    private func numberField(_ title: String, unit: String, value: Binding<Double>) -> some View {
        LabeledContent(title) {
            HStack {
                TextField("0", value: value, format: .number.precision(.fractionLength(0...2)))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                Text(unit).foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

/// Verteilung des Volumens einer Einheit auf die Muskelgruppen (Balken + Legende)
private struct VolumeDistribution: View {
    let volumes: [MuscleVolume]
    let total: Double

    var body: some View {
        let sum = max(volumes.reduce(0) { $0 + $1.volume }, 1)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("Volumen dieser Einheit")
                Spacer()
                Text(Format.kg(total)).font(Theme.display(18)).foregroundStyle(Theme.text)
            }
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(Array(volumes.enumerated()), id: \.element.id) { index, item in
                        Rectangle()
                            .fill(Theme.volumeShades[min(index, Theme.volumeShades.count - 1)])
                            .frame(width: max(0, (geo.size.width - CGFloat(volumes.count - 1) * 2) * item.volume / sum))
                    }
                }
            }
            .frame(height: 10)
            .clipShape(Capsule())
            ForEach(Array(volumes.enumerated()), id: \.element.id) { index, item in
                HStack(spacing: 8) {
                    Circle().fill(Theme.volumeShades[min(index, Theme.volumeShades.count - 1)]).frame(width: 8, height: 8)
                    Text(item.muscle.displayName).foregroundStyle(Theme.textTertiary)
                    Spacer()
                    Text(Format.kg(item.volume)).monospacedDigit().foregroundStyle(Theme.textTertiary)
                }
                .font(.subheadline)
            }
        }
        .padding(.vertical, 6)
    }
}

struct ExerciseLogSection: View {
    @Bindable var log: ExerciseLog
    @Environment(\.modelContext) private var context

    var body: some View {
        Section {
            HStack(alignment: .firstTextBaseline) {
                Text(log.exercise?.name ?? "Übung").font(.body.weight(.semibold))
                Text("· " + (log.exercise?.primaryMuscle.displayName ?? ""))
                    .font(.footnote).foregroundStyle(Theme.textSecondary)
                Spacer()
                Text(Format.kg(log.volume)).font(Theme.display(15)).foregroundStyle(Theme.strength)
                Menu {
                    Button("Übung entfernen", systemImage: "trash", role: .destructive) { context.delete(log) }
                } label: {
                    Image(systemName: "ellipsis").frame(width: 32, height: 32)
                }
                .foregroundStyle(Theme.textSecondary)
                .accessibilityLabel("Optionen für \(log.exercise?.name ?? "Übung")")
            }
            HStack {
                Text("Satz").frame(width: 32, alignment: .leading)
                Text("Wdh").frame(width: 56)
                Text("kg").frame(width: 72)
                Spacer()
                Text("Volumen")
            }
            .font(.caption2.weight(.medium))
            .textCase(.uppercase)
            .foregroundStyle(Theme.textSecondary)

            let sets = log.sortedSets
            ForEach(Array(sets.enumerated()), id: \.element.id) { index, set in
                SetRow(index: index + 1, set: set)
            }
            .onDelete { offsets in
                for index in offsets { context.delete(sets[index]) }
            }
            Button { addSet() } label: {
                Label("Satz hinzufügen", systemImage: "plus").font(.subheadline.weight(.semibold))
            }
        }
        .listRowBackground(Theme.surface)
        .listRowSeparator(.hidden)
    }

    /// Neuer Satz übernimmt Wdh./Gewicht des letzten Satzes.
    private func addSet() {
        let last = log.sortedSets.last
        log.sets.append(SetLog(order: (last?.order ?? -1) + 1,
                               reps: last?.reps ?? 10,
                               weightKg: last?.weightKg ?? 0))
    }
}

struct SetRow: View {
    let index: Int
    @Bindable var set: SetLog

    var body: some View {
        HStack {
            Text("\(index)").foregroundStyle(Theme.textSecondary).frame(width: 32, alignment: .leading)
            field(TextField("Wdh", value: $set.reps, format: .number).keyboardType(.numberPad), width: 56)
            field(TextField("kg", value: $set.weightKg, format: .number.precision(.fractionLength(0...2)))
                    .keyboardType(.decimalPad), width: 72)
            Spacer()
            Text(Format.kg(set.volume)).monospacedDigit().foregroundStyle(Theme.textSecondary)
        }
    }

    private func field(_ content: some View, width: CGFloat) -> some View {
        content
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.vertical, 7)
            .frame(width: width)
            .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
