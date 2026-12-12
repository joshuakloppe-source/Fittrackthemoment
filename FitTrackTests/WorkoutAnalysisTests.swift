import XCTest
@testable import FitTrack

final class WorkoutAnalysisTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 0)

    func testSplitsInterpolateKilometerBoundaries() {
        // 2,5 km in 5 gleichmäßigen 500-m-Samples à 150 s → 5:00 /km
        let samples = (0..<5).map { i in
            WorkoutAnalysis.DistanceSample(start: start.addingTimeInterval(Double(i) * 150),
                                           end: start.addingTimeInterval(Double(i + 1) * 150),
                                           meters: 500)
        }
        let splits = WorkoutAnalysis.splits(from: samples, workoutStart: start)
        XCTAssertEqual(splits.fullKmSeconds.count, 2)
        XCTAssertEqual(splits.fullKmSeconds[0], 300, accuracy: 0.001)
        XCTAssertEqual(splits.fullKmSeconds[1], 300, accuracy: 0.001)
        XCTAssertEqual(splits.partialMeters, 500, accuracy: 0.001)
        XCTAssertEqual(splits.partialSeconds, 150, accuracy: 0.001)
    }

    func testSplitsWithOneLongSample() {
        let samples = [WorkoutAnalysis.DistanceSample(start: start, end: start.addingTimeInterval(1200), meters: 3000)]
        let splits = WorkoutAnalysis.splits(from: samples, workoutStart: start)
        XCTAssertEqual(splits.fullKmSeconds, [400, 400, 400])
        XCTAssertEqual(splits.partialMeters, 0)
    }

    func testZoneSeconds() {
        let samples = [
            WorkoutAnalysis.HeartRateSample(date: start, bpm: 100),                       // 52 % → Z1
            WorkoutAnalysis.HeartRateSample(date: start.addingTimeInterval(10), bpm: 150), // 79 % → Z3
            WorkoutAnalysis.HeartRateSample(date: start.addingTimeInterval(20), bpm: 180), // 95 % → Z5
        ]
        let zones = WorkoutAnalysis.zoneSeconds(from: samples, maxHeartRate: 190,
                                                workoutEnd: start.addingTimeInterval(100))
        XCTAssertEqual(zones, [10, 0, 10, 0, 30]) // letzte Lücke auf 30 s gekappt
    }

    func testDownsampleKeepsEnds() {
        let points = Array(0..<1000)
        let result = WorkoutAnalysis.downsample(points, maxPoints: 10)
        XCTAssertEqual(result.count, 10)
        XCTAssertEqual(result.first, 0)
        XCTAssertEqual(result.last, 999)
    }
}
