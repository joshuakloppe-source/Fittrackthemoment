import SwiftUI
import SwiftData

struct HealthImportView: View {
    @EnvironmentObject private var health: HealthKitManager
    @Environment(\.modelContext) private var context
    @Query private var sessions: [TrainingSession]
    @AppStorage("maxHeartRate") private var maxHeartRate = 190
    @State private var workouts: [ImportedWorkout] = []
    @State private var isLoading = false
    @State private var importing: Set<UUID> = []
    @State private var days = 30

    private var importedIDs: Set<UUID> { Set(sessions.compactMap(\.healthKitID)) }
    private var newWorkouts: [ImportedWorkout] { workouts.filter { !importedIDs.contains($0.id) } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Über Apple Health").font(.footnote).foregroundStyle(Theme.textSecondary)
                        Text("Apple Watch").font(Theme.display(34, relativeTo: .largeTitle)).foregroundStyle(Theme.text)
                    }
                    .padding(.top, 8)

                    statusCard

                    if let latest = workouts.first { latestCard(latest) }

                    HStack {
                        SectionLabel("Workouts der letzten \(days) Tage")
                        Spacer()
                        Menu {
                            Picker("Zeitraum", selection: $days) {
                                Text("7 Tage").tag(7)
                                Text("30 Tage").tag(30)
                                Text("90 Tage").tag(90)
                                Text("1 Jahr").tag(365)
                            }
                        } label: {
                            Image(systemName: "line.3.horizontal.decrease.circle").font(.title3)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Zeitraum wählen")
                    }

                    if newWorkouts.count > 1 {
                        Button {
                            Task { for workout in newWorkouts { await importWorkout(workout) } }
                        } label: {
                            Label("Alle \(newWorkouts.count) neuen übernehmen", systemImage: "square.and.arrow.down.on.square")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.strength)
                        .foregroundStyle(Theme.background)
                    }

                    LazyVStack(spacing: 8) {
                        ForEach(workouts) { workout in
                            WorkoutRow(workout: workout,
                                       state: importedIDs.contains(workout.id) ? .imported
                                            : importing.contains(workout.id) ? .importing : .new) {
                                Task { await importWorkout(workout) }
                            }
                        }
                    }

                    if let error = health.lastError {
                        Text(error).font(.footnote).foregroundStyle(Theme.cardio).card(padding: 14)
                    }

                    Stepper(value: $maxHeartRate, in: 140...220) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Maximalpuls: \(maxHeartRate) bpm").font(.subheadline)
                            Text("Grundlage für die Herzfrequenz-Zonen neuer Importe").font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .card(padding: 14)

                    Text("Starte dein Training auf der Apple Watch, z. B. in der Workout-App mit Laufen, Radfahren oder Fußball. Nach der Synchronisierung mit Apple Health übernimmt FitTrack Dauer, Distanz, Kalorien, Puls, Kilometer-Splits, Herzfrequenz-Zonen und die GPS-Route.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            .toolbar(.hidden, for: .navigationBar)
            .task { if workouts.isEmpty && health.isAvailable { await load() } }
            .onChange(of: days) { Task { await load() } }
        }
    }

    private var statusCard: some View {
        HStack(spacing: 12) {
            Circle().fill(health.didRequestAuthorization ? Theme.strength : Theme.textSecondary).frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(health.isAvailable ? (health.didRequestAuthorization ? "Verbunden" : "Noch nicht verbunden") : "Nicht verfügbar")
                    .font(.subheadline.weight(.semibold))
                if let sync = health.lastSync {
                    Text("Zuletzt synchronisiert \(sync.formatted(.relative(presentation: .named)))")
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer()
            Button { Task { await load() } } label: {
                Group {
                    if isLoading { ProgressView() } else { Image(systemName: "arrow.clockwise").font(.body.weight(.semibold)) }
                }
                .frame(width: 44, height: 44)
                .background(Theme.surfaceRaised, in: Circle())
            }
            .foregroundStyle(Theme.text)
            .disabled(isLoading || !health.isAvailable)
            .accessibilityLabel("Workouts neu laden")
        }
        .card(padding: 14)
    }

    private func latestCard(_ workout: ImportedWorkout) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(workout.activity.displayName).font(.headline)
                Spacer()
                Text(workout.start.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
                    .font(.caption).foregroundStyle(Theme.textSecondary)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                StatTile(label: "Dauer", value: Format.minutes(workout.duration), background: Theme.surfaceRaised)
                StatTile(label: "Distanz", value: workout.distanceMeters.map { Format.km($0) } ?? "–", background: Theme.surfaceRaised)
                StatTile(label: "Ø Herzfrequenz", value: workout.averageHeartRate.map { "\(Int($0.rounded())) bpm" } ?? "–",
                         background: Theme.surfaceRaised)
                StatTile(label: "Aktive Kalorien", value: workout.activeCalories.map { "\(Int($0.rounded())) kcal" } ?? "–",
                         background: Theme.surfaceRaised)
            }
        }
        .card(radius: 20)
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        if !health.didRequestAuthorization { await health.requestAuthorization() }
        do {
            let start = Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .distantPast
            workouts = try await health.fetchWorkouts(since: start)
            health.lastError = workouts.isEmpty ? "Keine Workouts gefunden. Prüfe die Health-Berechtigungen in den iOS-Einstellungen." : nil
        } catch {
            health.lastError = error.localizedDescription
        }
    }

    private func importWorkout(_ workout: ImportedWorkout) async {
        guard !importedIDs.contains(workout.id), !importing.contains(workout.id) else { return }
        importing.insert(workout.id)
        defer { importing.remove(workout.id) }

        let details = await health.details(for: workout.workout, maxHeartRate: Double(maxHeartRate))
        guard !importedIDs.contains(workout.id) else { return }

        let session = TrainingSession(activity: workout.activity, date: workout.start)
        session.durationSeconds = workout.duration
        session.distanceMeters = workout.distanceMeters
        session.activeCalories = workout.activeCalories
        session.averageHeartRate = workout.averageHeartRate
        session.healthKitID = workout.id
        session.elevationGainMeters = details.elevationGainMeters
        session.splitSeconds = details.splits.fullKmSeconds
        session.partialSplitMeters = details.splits.partialMeters
        session.partialSplitSeconds = details.splits.partialSeconds
        session.zoneSeconds = details.zoneSeconds
        session.routeLatitudes = details.route.map(\.latitude)
        session.routeLongitudes = details.route.map(\.longitude)
        session.notes = "Importiert aus Apple Health (\(workout.sourceName))"
        context.insert(session)
    }
}

private struct WorkoutRow: View {
    enum ImportState { case new, importing, imported }

    let workout: ImportedWorkout
    let state: ImportState
    let onImport: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ActivityIcon(activity: workout.activity, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.activity.displayName).font(.subheadline.weight(.semibold))
                Text(details).font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(2)
            }
            Spacer(minLength: 8)
            switch state {
            case .imported:
                Label("Importiert", systemImage: "checkmark")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .labelStyle(ImportedLabelStyle())
            case .importing:
                ProgressView().frame(width: 44, height: 36)
            case .new:
                Button("Übernehmen", action: onImport)
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 36)
                    .foregroundStyle(Theme.background)
                    .background(Theme.strength, in: Capsule())
                    .buttonStyle(.plain)
            }
        }
        .card(padding: 14)
    }

    private var details: String {
        var parts = [workout.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)),
                     Format.minutes(workout.duration)]
        if let m = workout.distanceMeters, m > 0 { parts.append(Format.km(m)) }
        if let hr = workout.averageHeartRate { parts.append("Ø \(Int(hr.rounded())) bpm") }
        return parts.joined(separator: " · ")
    }
}

private struct ImportedLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.foregroundStyle(Theme.strength).fontWeight(.bold)
            configuration.title
        }
    }
}
