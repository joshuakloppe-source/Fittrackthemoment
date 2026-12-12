import SwiftUI
import SwiftData
import MapKit

/// Detail-Screen für Joggen, Radfahren, Fußball & Co. (Design: „5 · Cardio-Detail“).
struct CardioDetailView: View {
    let session: TrainingSession
    @Query(sort: \TrainingSession.date, order: .reverse) private var allSessions: [TrainingSession]

    private var activity: ActivityType { session.activity }
    private var usesSpeed: Bool { activity == .cycling }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.displayTitle).font(Theme.display(30)).foregroundStyle(Theme.text)
                    if let comparison {
                        Text(comparison).font(.footnote.weight(.medium)).foregroundStyle(Theme.cardio)
                    } else {
                        Text(activity.displayName).font(.footnote.weight(.medium)).foregroundStyle(Theme.cardio)
                    }
                }

                if route.count > 1 { RouteMapView(coordinates: route) }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(stats, id: \.label) { stat in
                        StatTile(label: stat.label, value: stat.value, color: stat.highlight ? Theme.cardio : Theme.text)
                    }
                }

                if !splitRows.isEmpty { splitsCard }
                if session.zoneSeconds.reduce(0, +) > 0 { HeartRateZonesCard(zoneSeconds: session.zoneSeconds) }

                if !session.notes.isEmpty {
                    Text(session.notes).font(.subheadline).foregroundStyle(Theme.textTertiary).card()
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationBarTitleDisplayMode(.inline)
        .tint(Theme.cardio)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Label {
                    Text(session.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()))
                } icon: {
                    if session.healthKitID != nil { Image(systemName: "applewatch") }
                }
                .labelStyle(.titleAndIcon)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
            }
            ToolbarItem(placement: .primaryAction) {
                NavigationLink("Bearbeiten", value: SessionRoute.edit(session))
            }
        }
    }

    // MARK: Kennzahlen

    private struct Stat { let label: String; let value: String; var highlight = false }

    private var stats: [Stat] {
        var result: [Stat] = []
        if let m = session.distanceMeters, m > 0 { result.append(Stat(label: "Distanz", value: Format.km(m), highlight: true)) }
        if session.durationSeconds > 0 { result.append(Stat(label: "Zeit", value: Format.clock(session.durationSeconds))) }
        if let pace = session.averagePaceSecondsPerKm, activity != .football {
            result.append(usesSpeed ? Stat(label: "Ø Tempo", value: Format.speed(secondsPerKm: pace), highlight: true)
                                    : Stat(label: "Ø Pace", value: Format.pace(secondsPerKm: pace), highlight: true))
        }
        if let hr = session.averageHeartRate { result.append(Stat(label: "Ø Puls", value: "\(Int(hr.rounded())) bpm")) }
        if let kcal = session.activeCalories { result.append(Stat(label: "Kalorien", value: "\(Int(kcal.rounded())) kcal")) }
        if let up = session.elevationGainMeters, up > 0 { result.append(Stat(label: "Höhenmeter", value: "\(Int(up.rounded())) m")) }
        return result
    }

    /// Vergleich mit der letzten Einheit derselben Sportart.
    private var comparison: String? {
        guard let previous = allSessions.first(where: {
            $0.activity == activity && $0.date < session.date && $0.persistentModelID != session.persistentModelID
                && ($0.distanceMeters ?? 0) > 0
        }) else { return nil }

        if activity == .football {
            let diff = (session.distanceMeters ?? 0) - (previous.distanceMeters ?? 0)
            guard abs(diff) >= 100 else { return "Gleiche Laufleistung wie im letzten Training" }
            return "\(Format.km(abs(diff))) \(diff > 0 ? "mehr" : "weniger") als im letzten Training"
        }
        guard let pace = session.averagePaceSecondsPerKm, let previousPace = previous.averagePaceSecondsPerKm else { return nil }
        if usesSpeed {
            let diff = 3600 / pace - 3600 / previousPace
            guard abs(diff) >= 0.1 else { return "Gleiches Tempo wie bei der letzten Fahrt" }
            return "\(abs(diff).formatted(.number.precision(.fractionLength(1)))) km/h \(diff > 0 ? "schneller" : "langsamer") als bei der letzten Fahrt"
        }
        let diff = Int((previousPace - pace).rounded())
        guard diff != 0 else { return "Gleiche Pace wie beim letzten Mal" }
        return "\(abs(diff)) s/km \(diff > 0 ? "schneller" : "langsamer") als beim letzten Mal"
    }

    // MARK: Route

    private var route: [CLLocationCoordinate2D] {
        zip(session.routeLatitudes, session.routeLongitudes).map { CLLocationCoordinate2D(latitude: $0, longitude: $1) }
    }

    // MARK: Splits

    private struct SplitRow: Identifiable { let id: Int; let label: String; let secondsPerKm: Double }

    private var splitRows: [SplitRow] {
        guard [.running, .hiking, .cycling].contains(activity) else { return [] }
        var rows = session.splitSeconds.enumerated().map { SplitRow(id: $0.offset, label: "km \($0.offset + 1)", secondsPerKm: $0.element) }
        if session.partialSplitMeters > 0, session.partialSplitSeconds > 0 {
            let km = session.partialSplitMeters / 1000
            rows.append(SplitRow(id: rows.count, label: km.formatted(.number.precision(.fractionLength(1))) + " km",
                                 secondsPerKm: session.partialSplitSeconds / km))
        }
        return rows
    }

    private var isNegativeSplit: Bool {
        let full = session.splitSeconds
        guard full.count >= 2, let first = full.first, let last = full.last else { return false }
        return last < first * 0.98
    }

    private var splitsCard: some View {
        let rows = splitRows
        let fastest = rows.map(\.secondsPerKm).min() ?? 1
        let slowest = rows.map(\.secondsPerKm).max() ?? 1
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionLabel(usesSpeed ? "Tempo pro Kilometer" : "Pace pro Kilometer")
                Spacer()
                if isNegativeSplit {
                    Text("Negativ-Split")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.background)
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(Theme.cardio, in: Capsule())
                }
            }
            ForEach(rows) { row in
                HStack(spacing: 10) {
                    Text(row.label).font(.footnote).foregroundStyle(Theme.textSecondary).frame(width: 52, alignment: .leading)
                    // Schnellster Abschnitt = voller Balken, langsamster = 60 %
                    ProgressBar(fraction: slowest == fastest ? 1 : 1 - 0.4 * (row.secondsPerKm - fastest) / (slowest - fastest),
                                color: Theme.cardio, height: 10)
                    Text(usesSpeed ? Format.speed(secondsPerKm: row.secondsPerKm) : Format.clock(row.secondsPerKm))
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Theme.text)
                        .frame(width: 72, alignment: .trailing)
                }
            }
        }
        .card(padding: 16)
    }
}

private struct RouteMapView: View {
    let coordinates: [CLLocationCoordinate2D]

    var body: some View {
        Map(initialPosition: .automatic, interactionModes: [.zoom, .pan]) {
            MapPolyline(coordinates: coordinates)
                .stroke(Theme.cardio, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            if let start = coordinates.first {
                Annotation("Start", coordinate: start) {
                    Circle().fill(Theme.strength).frame(width: 12, height: 12)
                }
                .annotationTitles(.hidden)
            }
            if let end = coordinates.last {
                Annotation("Ziel", coordinate: end) {
                    Circle().fill(Theme.text).frame(width: 10, height: 10)
                        .overlay(Circle().stroke(Theme.background, lineWidth: 2))
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
        .frame(height: 150)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityLabel("Strecke auf der Karte")
    }
}

struct HeartRateZonesCard: View {
    let zoneSeconds: [Double]

    var body: some View {
        let total = max(zoneSeconds.reduce(0, +), 1)
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Herzfrequenz-Zonen")
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(Array(zoneSeconds.enumerated()), id: \.offset) { index, seconds in
                        Rectangle()
                            .fill(Theme.zoneColors[index % Theme.zoneColors.count])
                            .frame(width: max(0, (geo.size.width - 8) * seconds / total))
                    }
                }
            }
            .frame(height: 12)
            .clipShape(Capsule())
            HStack {
                ForEach(Array(zoneSeconds.enumerated()), id: \.offset) { index, seconds in
                    Text("Z\(index + 1) \(Int((seconds / 60).rounded()))′")
                    if index < zoneSeconds.count - 1 { Spacer() }
                }
            }
            .font(.caption)
            .foregroundStyle(Theme.textTertiary)
        }
        .card(padding: 16)
        .accessibilityElement(children: .combine)
    }
}
