import Foundation

/// Reine Berechnungen für Cardio-Workouts (ohne HealthKit, daher testbar).
enum WorkoutAnalysis {
    struct DistanceSample {
        let start: Date
        let end: Date
        let meters: Double
    }

    struct HeartRateSample {
        let date: Date
        let bpm: Double
    }

    struct Splits: Equatable {
        var fullKmSeconds: [Double] = []
        var partialMeters: Double = 0
        var partialSeconds: Double = 0
    }

    /// Kilometer-Splits aus Distanz-Samples. Kilometergrenzen innerhalb eines
    /// Samples werden linear interpoliert.
    static func splits(from samples: [DistanceSample], workoutStart: Date, splitLength: Double = 1000) -> Splits {
        var result = Splits()
        var covered = 0.0          // zurückgelegte Meter
        var lastBoundaryTime = 0.0 // Sekunden seit Start an der letzten km-Grenze
        var lastEnd = 0.0

        for sample in samples.sorted(by: { $0.start < $1.start }) where sample.meters > 0 {
            let t0 = sample.start.timeIntervalSince(workoutStart)
            let t1 = sample.end.timeIntervalSince(workoutStart)
            var remaining = sample.meters
            var segmentStart = t0
            var segmentMeters = sample.meters
            while covered + remaining >= Double(result.fullKmSeconds.count + 1) * splitLength {
                let needed = Double(result.fullKmSeconds.count + 1) * splitLength - covered
                let boundary = segmentStart + (t1 - segmentStart) * (needed / segmentMeters)
                result.fullKmSeconds.append(boundary - lastBoundaryTime)
                lastBoundaryTime = boundary
                covered += needed
                remaining -= needed
                segmentMeters = remaining
                segmentStart = boundary
                if remaining <= 0 { break }
            }
            covered += max(remaining, 0)
            lastEnd = max(lastEnd, t1)
        }
        let rest = covered - Double(result.fullKmSeconds.count) * splitLength
        if rest >= 50 { // Mini-Reste unter 50 m ignorieren
            result.partialMeters = rest
            result.partialSeconds = lastEnd - lastBoundaryTime
        }
        return result
    }

    /// Sekunden in den Zonen 1–5 (Anteil der maximalen Herzfrequenz:
    /// <60 %, 60–70 %, 70–80 %, 80–90 %, ≥90 %).
    static func zoneSeconds(from samples: [HeartRateSample], maxHeartRate: Double, workoutEnd: Date,
                            maxGap: TimeInterval = 30) -> [Double] {
        var zones = Array(repeating: 0.0, count: 5)
        guard maxHeartRate > 0 else { return zones }
        let sorted = samples.sorted { $0.date < $1.date }
        for (i, sample) in sorted.enumerated() {
            let next = i + 1 < sorted.count ? sorted[i + 1].date : workoutEnd
            let duration = min(max(next.timeIntervalSince(sample.date), 0), maxGap)
            zones[zone(for: sample.bpm, maxHeartRate: maxHeartRate)] += duration
        }
        return zones
    }

    static func zone(for bpm: Double, maxHeartRate: Double) -> Int {
        switch bpm / maxHeartRate {
        case ..<0.6: 0
        case ..<0.7: 1
        case ..<0.8: 2
        case ..<0.9: 3
        default: 4
        }
    }

    /// Dünnt eine Route auf höchstens `maxPoints` Punkte aus (Start und Ziel bleiben).
    static func downsample<T>(_ points: [T], maxPoints: Int = 600) -> [T] {
        guard points.count > maxPoints, maxPoints > 1 else { return points }
        let step = Double(points.count - 1) / Double(maxPoints - 1)
        return (0..<maxPoints).map { points[Int((Double($0) * step).rounded())] }
    }
}
