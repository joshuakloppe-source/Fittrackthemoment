import SwiftUI
import SwiftData

struct VolumeView: View {
    @Query(sort: \TrainingSession.date, order: .reverse) private var sessions: [TrainingSession]
    @AppStorage("countSecondaryMuscles") private var countSecondary = false
    @State private var range: TimeRange = .week

    enum TimeRange: String, CaseIterable, Identifiable {
        case week = "7 Tage", month = "30 Tage", quarter = "90 Tage", all = "Gesamt"
        var id: String { rawValue }
        var startDate: Date? {
            let days: Int? = switch self {
            case .week: 7
            case .month: 30
            case .quarter: 90
            case .all: nil
            }
            return days.flatMap { Calendar.current.date(byAdding: .day, value: -$0, to: .now) }
        }
    }

    /// Muskelgruppen, die regelmäßig trainiert werden sollten (für den Hinweis)
    private static let trackedMuscles: [MuscleGroup] = MuscleGroup.allCases.filter { $0 != .other && $0 != .forearms }

    private var factor: Double { countSecondary ? 0.5 : 0 }

    private var filteredSessions: [TrainingSession] {
        guard let start = range.startDate else { return sessions }
        return sessions.filter { $0.date >= start }
    }

    var body: some View {
        let data = VolumeCalculator.ranked(VolumeCalculator.entries(from: filteredSessions), secondaryFactor: factor)
        let maxVolume = data.first?.volume ?? 1
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Wiederholungen × kg").font(.footnote).foregroundStyle(Theme.textSecondary)
                        Text("Volumen").font(Theme.display(34, relativeTo: .largeTitle)).foregroundStyle(Theme.text)
                    }
                    .padding(.top, 8)

                    rangePicker

                    if data.isEmpty {
                        ContentUnavailableView("Kein Volumen im Zeitraum", systemImage: "chart.bar",
                                               description: Text("Erfasse Sätze mit Gewicht in einer Gym-Einheit."))
                            .card()
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .firstTextBaseline) {
                                SectionLabel("Pro Muskelgruppe")
                                Spacer()
                                Text(Format.kg(data.reduce(0) { $0 + $1.volume }))
                                    .font(Theme.display(20)).foregroundStyle(Theme.strength)
                            }
                            .padding(.bottom, 4)
                            ForEach(data) { item in
                                HStack(spacing: 10) {
                                    Text(item.muscle.displayName).font(.subheadline).frame(width: 96, alignment: .leading)
                                    ProgressBar(fraction: item.volume / maxVolume)
                                    Text(item.volume.formatted(.number.precision(.fractionLength(0))))
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(Theme.textTertiary)
                                        .frame(width: 64, alignment: .trailing)
                                }
                                .frame(height: 32)
                                .accessibilityElement(children: .combine)
                            }
                        }
                        .card(radius: 20)
                    }

                    if range != .all, let hint = untrainedHint(trained: Set(data.map(\.muscle))) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundStyle(Theme.cardio)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Im Zeitraum nicht trainiert").font(.subheadline.weight(.semibold))
                                Text(hint).font(.footnote).foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .card(padding: 14)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Toggle("Hilfsmuskeln zu 50 % mitzählen", isOn: $countSecondary)
                            .font(.subheadline)
                            .tint(Theme.strength)
                            .card(padding: 14)
                        Text("Volumen = Wiederholungen × Gewicht (kg), summiert über alle Sätze. Standardmäßig zählt jeder Satz für den Hauptmuskel der Übung. Übungen ohne Zusatzgewicht haben kein Volumen.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var rangePicker: some View {
        HStack(spacing: 3) {
            ForEach(TimeRange.allCases) { option in
                Button { range = option } label: {
                    Text(option.rawValue)
                        .font(.footnote.weight(range == option ? .semibold : .medium))
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .foregroundStyle(range == option ? Theme.background : Theme.textTertiary)
                        .background(range == option ? Theme.strength : .clear,
                                    in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(range == option ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    /// z. B. „Rücken (vor 9 Tagen), Bizeps (vor 9 Tagen), Bauch (noch nie)“
    private func untrainedHint(trained: Set<MuscleGroup>) -> String? {
        let missing = Self.trackedMuscles.filter { !trained.contains($0) }
        guard !missing.isEmpty else { return nil }
        let lastDates = lastTrainedDates()
        return missing.map { muscle in
            guard let date = lastDates[muscle] else { return "\(muscle.displayName) (noch nie)" }
            let days = Calendar.current.dateComponents([.day], from: date, to: .now).day ?? 0
            return "\(muscle.displayName) (vor \(days) Tagen)"
        }
        .joined(separator: ", ")
    }

    private func lastTrainedDates() -> [MuscleGroup: Date] {
        var result: [MuscleGroup: Date] = [:]
        for session in sessions { // absteigend sortiert → erster Treffer ist der jüngste
            let volumes = VolumeCalculator.volumeByMuscle(VolumeCalculator.entries(from: [session]), secondaryFactor: factor)
            for muscle in volumes.keys where result[muscle] == nil {
                result[muscle] = session.date
            }
        }
        return result
    }
}
