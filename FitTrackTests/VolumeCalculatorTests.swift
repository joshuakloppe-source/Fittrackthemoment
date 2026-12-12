import XCTest
@testable import FitTrack

final class VolumeCalculatorTests: XCTestCase {
    func testVolumeIsRepsTimesKgPerPrimaryMuscle() {
        let entries = [
            VolumeEntry(primary: .chest, secondary: [.triceps], reps: 10, weightKg: 80),  // 800
            VolumeEntry(primary: .chest, secondary: [.triceps], reps: 8, weightKg: 85),   // 680
            VolumeEntry(primary: .quads, secondary: [.glutes], reps: 5, weightKg: 100),   // 500
        ]
        let result = VolumeCalculator.volumeByMuscle(entries)
        XCTAssertEqual(result[.chest], 1480)
        XCTAssertEqual(result[.quads], 500)
        XCTAssertNil(result[.triceps])
    }

    func testSecondaryFactor() {
        let entries = [VolumeEntry(primary: .chest, secondary: [.triceps, .shoulders], reps: 10, weightKg: 80)]
        let result = VolumeCalculator.volumeByMuscle(entries, secondaryFactor: 0.5)
        XCTAssertEqual(result[.chest], 800)
        XCTAssertEqual(result[.triceps], 400)
        XCTAssertEqual(result[.shoulders], 400)
    }

    func testBodyweightSetsHaveNoVolume() {
        let entries = [VolumeEntry(primary: .back, secondary: [], reps: 12, weightKg: 0)]
        XCTAssertTrue(VolumeCalculator.volumeByMuscle(entries).isEmpty)
    }

    func testRankedIsSortedDescending() {
        let entries = [
            VolumeEntry(primary: .biceps, secondary: [], reps: 10, weightKg: 10),
            VolumeEntry(primary: .back, secondary: [], reps: 10, weightKg: 60),
        ]
        XCTAssertEqual(VolumeCalculator.ranked(entries).map(\.muscle), [.back, .biceps])
    }
}
