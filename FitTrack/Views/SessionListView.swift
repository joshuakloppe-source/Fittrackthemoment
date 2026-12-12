import SwiftUI
import SwiftData

enum SessionRoute: Hashable {
    case detail(TrainingSession)
    case edit(TrainingSession)

    static func open(_ session: TrainingSession) -> SessionRoute {
        session.showsCardioDetail ? .detail(session) : .edit(session)
    }
}

struct SessionListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TrainingSession.date, order: .reverse) private var sessions: [TrainingSession]
    @State private var path: [SessionRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    WeekSummaryCard(sessions: sessions)
                    if sessions.isEmpty {
                        ContentUnavailableView("Noch kein Training",
                                               systemImage: "figure.strengthtraining.traditional",
                                               description: Text("Tippe auf +, um eine Einheit anzulegen, oder importiere Workouts von der Apple Watch."))
                            .padding(.top, 40)
                    } else {
                        SectionLabel("Letzte Einheiten")
                        LazyVStack(spacing: 10) {
                            ForEach(sessions) { session in
                                NavigationLink(value: SessionRoute.open(session)) {
                                    SessionCard(session: session)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("Bearbeiten", systemImage: "pencil") { path.append(.edit(session)) }
                                    Button("Löschen", systemImage: "trash", role: .destructive) { context.delete(session) }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: SessionRoute.self) { route in
                switch route {
                case .detail(let session): CardioDetailView(session: session)
                case .edit(let session): SessionEditorView(session: session)
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text(weekLabel).font(.footnote).foregroundStyle(Theme.textSecondary)
                Text("Training").font(Theme.display(34, relativeTo: .largeTitle)).foregroundStyle(Theme.text)
            }
            Spacer()
            Menu {
                ForEach(ActivityType.allCases) { type in
                    Button { create(type) } label: { Label(type.displayName, systemImage: type.symbol) }
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.background)
                    .frame(width: 44, height: 44)
                    .background(Theme.strength, in: Circle())
            }
            .accessibilityLabel("Neue Einheit")
        }
        .padding(.top, 8)
    }

    private var weekLabel: String {
        let calendar = Calendar.current
        let week = calendar.component(.weekOfYear, from: .now)
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: .now) else { return "KW \(week)" }
        let end = interval.end.addingTimeInterval(-1)
        return "KW \(week) · \(interval.start.formatted(.dateTime.day().month(.abbreviated))) – \(end.formatted(.dateTime.day().month(.abbreviated)))"
    }

    private func create(_ type: ActivityType) {
        let session = TrainingSession(activity: type)
        context.insert(session)
        path.append(.edit(session))
    }
}

private struct WeekSummaryCard: View {
    let sessions: [TrainingSession]

    private var thisWeek: [TrainingSession] {
        guard let interval = Calendar.current.dateInterval(of: .weekOfYear, for: .now) else { return [] }
        return sessions.filter { interval.contains($0.date) }
    }

    var body: some View {
        let week = thisWeek
        let volume = week.reduce(0) { $0 + $1.totalVolume }
        let distance = week.reduce(0) { $0 + ($1.distanceMeters ?? 0) }
        HStack(spacing: 8) {
            summary("Einheiten", "\(week.count)", Theme.text)
            summary("Volumen", Format.tonnes(volume), Theme.strength)
            summary("Distanz", Format.km(distance), Theme.cardio)
        }
        .card(padding: 18, radius: 20)
    }

    private func summary(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(Theme.textSecondary)
            Text(value).font(Theme.display(24)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SessionCard: View {
    let session: TrainingSession

    var body: some View {
        HStack(spacing: 14) {
            ActivityIcon(activity: session.activity)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(session.displayTitle).font(.body.weight(.semibold)).foregroundStyle(Theme.text)
                    if session.healthKitID != nil {
                        Image(systemName: "applewatch").font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                }
                Text(subtitle).font(.footnote).foregroundStyle(Theme.textSecondary).lineLimit(2)
            }
            Spacer(minLength: 8)
            Text(headline)
                .font(Theme.display(16))
                .foregroundStyle(session.activity.accent)
                .lineLimit(1)
        }
        .card(padding: 14)
    }

    /// Rechte Kennzahl: Volumen bei Kraft, Distanz bei Cardio
    private var headline: String {
        if !session.exerciseLogs.isEmpty && !session.activity.isCardio { return Format.kg(session.totalVolume) }
        if let meters = session.distanceMeters, meters > 0 { return Format.km(meters) }
        if !session.exerciseLogs.isEmpty { return Format.kg(session.totalVolume) }
        return session.durationSeconds > 0 ? Format.minutes(session.durationSeconds) : ""
    }

    private var subtitle: String {
        var parts = [session.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))]
        if !session.exerciseLogs.isEmpty { parts.append("\(session.exerciseLogs.count) Übungen") }
        if session.activity == .running || session.activity == .hiking, let pace = session.averagePaceSecondsPerKm {
            parts.append(Format.clock(session.durationSeconds))
            parts.append(Format.pace(secondsPerKm: pace))
        } else if session.durationSeconds > 0 {
            parts.append(Format.minutes(session.durationSeconds))
        }
        if session.activity == .football, let hr = session.averageHeartRate {
            parts.append("Ø \(Int(hr.rounded())) bpm")
        }
        return parts.joined(separator: " · ")
    }
}
