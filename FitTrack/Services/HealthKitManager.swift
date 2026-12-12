import Foundation
import HealthKit
import CoreLocation

/// Liest Workouts aus Apple Health. Alles, was die Apple Watch aufzeichnet
/// (Workout-App, Strava, Nike Run Club …), landet dort und kann importiert werden.
@MainActor
final class HealthKitManager: ObservableObject {
    private let store = HKHealthStore()
    @Published var lastError: String?
    @Published private(set) var didRequestAuthorization = false
    @Published private(set) var lastSync: Date?

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    static let importedTypes: [HKWorkoutActivityType] = [
        .running, .cycling, .soccer, .swimming, .hiking, .walking,
        .traditionalStrengthTraining, .functionalStrengthTraining,
    ]

    func requestAuthorization() async {
        guard isAvailable else {
            lastError = "Apple Health ist auf diesem Gerät nicht verfügbar."
            return
        }
        let read: Set<HKObjectType> = [
            HKObjectType.workoutType(),
            HKSeriesType.workoutRoute(),
            HKQuantityType(.heartRate),
            HKQuantityType(.activeEnergyBurned),
            HKQuantityType(.distanceWalkingRunning),
            HKQuantityType(.distanceCycling),
            HKQuantityType(.distanceSwimming),
        ]
        do {
            try await store.requestAuthorization(toShare: [], read: read)
            didRequestAuthorization = true
        } catch {
            lastError = error.localizedDescription
        }
    }

    func fetchWorkouts(since start: Date) async throws -> [ImportedWorkout] {
        let datePredicate = HKQuery.predicateForSamples(withStart: start, end: nil)
        let typePredicate = NSCompoundPredicate(
            orPredicateWithSubpredicates: Self.importedTypes.map { HKQuery.predicateForWorkouts(with: $0) }
        )
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [datePredicate, typePredicate])
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.workout(predicate)],
            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)],
            limit: 500
        )
        let workouts = try await descriptor.result(for: store)
        lastSync = .now
        return workouts.map(ImportedWorkout.init)
    }

    // MARK: - Details für den Cardio-Screen

    /// Lädt Splits, Herzfrequenz-Zonen und GPS-Route eines Workouts.
    /// Fehlende Daten (z. B. kein GPS beim Fußball in der Halle) ergeben einfach leere Werte.
    func details(for workout: HKWorkout, maxHeartRate: Double) async -> WorkoutDetails {
        let predicate = HKQuery.predicateForObjects(from: workout)

        let distanceType: HKQuantityType = switch workout.workoutActivityType {
        case .cycling: HKQuantityType(.distanceCycling)
        case .swimming: HKQuantityType(.distanceSwimming)
        default: HKQuantityType(.distanceWalkingRunning)
        }
        let distanceSamples = (try? await quantitySamples(distanceType, predicate: predicate)) ?? []
        let splits = WorkoutAnalysis.splits(
            from: distanceSamples.map {
                .init(start: $0.startDate, end: $0.endDate, meters: $0.quantity.doubleValue(for: .meter()))
            },
            workoutStart: workout.startDate
        )

        let bpmUnit = HKUnit.count().unitDivided(by: .minute())
        let heartRateSamples = (try? await quantitySamples(HKQuantityType(.heartRate), predicate: predicate)) ?? []
        let zones = WorkoutAnalysis.zoneSeconds(
            from: heartRateSamples.map { .init(date: $0.startDate, bpm: $0.quantity.doubleValue(for: bpmUnit)) },
            maxHeartRate: maxHeartRate,
            workoutEnd: workout.endDate
        )

        let locations = (try? await routeLocations(for: workout)) ?? []
        let route = WorkoutAnalysis.downsample(locations.map(\.coordinate))

        let elevation = (workout.metadata?[HKMetadataKeyElevationAscended] as? HKQuantity)?.doubleValue(for: .meter())

        return WorkoutDetails(splits: splits, zoneSeconds: zones, route: route, elevationGainMeters: elevation)
    }

    private func quantitySamples(_ type: HKQuantityType, predicate: NSPredicate) async throws -> [HKQuantitySample] {
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: type, predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        return try await descriptor.result(for: store)
    }

    private func routeLocations(for workout: HKWorkout) async throws -> [CLLocation] {
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.sample(type: HKSeriesType.workoutRoute(), predicate: HKQuery.predicateForObjects(from: workout))],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        let routes = try await descriptor.result(for: store).compactMap { $0 as? HKWorkoutRoute }
        var all: [CLLocation] = []
        for route in routes {
            all += try await locations(of: route)
        }
        return all
    }

    private func locations(of route: HKWorkoutRoute) async throws -> [CLLocation] {
        let store = self.store
        return try await withCheckedThrowingContinuation { continuation in
            var collected: [CLLocation] = []
            var finished = false
            let query = HKWorkoutRouteQuery(route: route) { _, locations, done, error in
                guard !finished else { return }
                if let error {
                    finished = true
                    continuation.resume(throwing: error)
                    return
                }
                collected += locations ?? []
                if done {
                    finished = true
                    continuation.resume(returning: collected)
                }
            }
            store.execute(query)
        }
    }
}

struct WorkoutDetails {
    var splits: WorkoutAnalysis.Splits
    var zoneSeconds: [Double]
    var route: [CLLocationCoordinate2D]
    var elevationGainMeters: Double?
}

struct ImportedWorkout: Identifiable {
    let id: UUID
    let workout: HKWorkout
    let activity: ActivityType
    let start: Date
    let duration: TimeInterval
    let distanceMeters: Double?
    let activeCalories: Double?
    let averageHeartRate: Double?
    let sourceName: String

    init(_ workout: HKWorkout) {
        self.workout = workout
        id = workout.uuid
        activity = ActivityType(healthKit: workout.workoutActivityType)
        start = workout.startDate
        duration = workout.duration
        sourceName = workout.sourceRevision.source.name

        let distanceTypes: [HKQuantityTypeIdentifier] = [.distanceWalkingRunning, .distanceCycling, .distanceSwimming]
        distanceMeters = distanceTypes.lazy
            .compactMap { workout.statistics(for: HKQuantityType($0))?.sumQuantity()?.doubleValue(for: .meter()) }
            .first
        activeCalories = workout.statistics(for: HKQuantityType(.activeEnergyBurned))?
            .sumQuantity()?.doubleValue(for: .kilocalorie())
        averageHeartRate = workout.statistics(for: HKQuantityType(.heartRate))?
            .averageQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
    }
}

extension ActivityType {
    init(healthKit type: HKWorkoutActivityType) {
        switch type {
        case .running: self = .running
        case .cycling: self = .cycling
        case .soccer: self = .football
        case .swimming: self = .swimming
        case .hiking, .walking: self = .hiking
        case .traditionalStrengthTraining, .functionalStrengthTraining: self = .strength
        default: self = .other
        }
    }
}
