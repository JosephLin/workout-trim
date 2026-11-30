import SwiftUI
import HealthKit
import CoreLocation
import Charts
import MapKit

// MARK: - HealthKit

let store = HKHealthStore()

/// Quantity types copied into the trimmed workout.
let copiedTypes: [HKQuantityType] = [
    HKQuantityType(.distanceCycling),
    HKQuantityType(.distanceWalkingRunning),
    HKQuantityType(.activeEnergyBurned),
    HKQuantityType(.basalEnergyBurned),
    HKQuantityType(.heartRate),
    HKQuantityType(.cyclingPower),
    HKQuantityType(.cyclingCadence),
    HKQuantityType(.cyclingSpeed),
]

func requestAuth() async throws {
    let types: Set<HKSampleType> = Set(copiedTypes).union([HKObjectType.workoutType(), HKSeriesType.workoutRoute()])
    try await store.requestAuthorization(toShare: types, read: types)
}

func loadWorkouts() async throws -> [HKWorkout] {
    let since = Calendar.current.date(byAdding: .day, value: -60, to: .now)!
    let q = HKSampleQueryDescriptor(
        predicates: [.workout(HKQuery.predicateForSamples(withStart: since, end: nil))],
        sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
        limit: 100)
    return try await q.result(for: store)
}

func loadRoute(for w: HKWorkout) async throws -> [CLLocation] {
    let q = HKSampleQueryDescriptor(
        predicates: [.sample(type: HKSeriesType.workoutRoute(), predicate: HKQuery.predicateForObjects(from: w))],
        sortDescriptors: [SortDescriptor(\.startDate)])
    var locs: [CLLocation] = []
    for case let route as HKWorkoutRoute in try await q.result(for: store) {
        for try await loc in HKWorkoutRouteQueryDescriptor(route).results(for: store) { locs.append(loc) }
    }
    return locs.sorted { $0.timestamp < $1.timestamp }
}

func loadSamples(for w: HKWorkout) async throws -> [HKQuantitySample] {
    var all: [HKQuantitySample] = []
    for t in copiedTypes {
        let q = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: t, predicate: HKQuery.predicateForObjects(from: w))],
            sortDescriptors: [SortDescriptor(\.startDate)])
        all += (try? await q.result(for: store)) ?? []
    }
    return all
}

/// Saves a new workout covering [start, end] with copies of the given samples and route points.
@discardableResult
func saveWorkout(activity: HKWorkoutActivityType, indoor: Bool, start: Date, end: Date,
                 samples: [HKQuantitySample], route: [CLLocation], metadata: [String: Any]) async throws -> HKWorkout {
    let config = HKWorkoutConfiguration()
    config.activityType = activity
    config.locationType = indoor ? .indoor : .outdoor
    let builder = HKWorkoutBuilder(healthStore: store, configuration: config, device: .local())
    try await builder.beginCollection(at: start)
    let copies = samples.map {
        HKQuantitySample(type: $0.quantityType, quantity: $0.quantity, start: $0.startDate, end: $0.endDate,
                         device: $0.device, metadata: nil)
    }
    if !copies.isEmpty { try await builder.addSamples(copies) }
    do { try await builder.addMetadata(metadata) }
    catch { try await builder.addMetadata([HKMetadataKeyIndoorWorkout: indoor]) }
    try await builder.endCollection(at: end)
    guard let workout = try await builder.finishWorkout() else {
        throw NSError(domain: "WorkoutTrim", code: 1, userInfo: [NSLocalizedDescriptionKey: "HealthKit didn't return the saved workout."])
    }
    if !route.isEmpty {
        let rb = HKWorkoutRouteBuilder(healthStore: store, device: .local())
        try await rb.insertRouteData(route)
        try await rb.finishRoute(with: workout, metadata: nil)
    }
    return workout
}

// MARK: - Formatting

let usUnits = Locale.current.measurementSystem == .us

func distanceText(_ meters: Double) -> String {
    usUnits ? String(format: "%.2f mi", meters / 1609.344) : String(format: "%.2f km", meters / 1000)
}

func durationText(_ s: TimeInterval) -> String {
    let f = DateComponentsFormatter()
    f.allowedUnits = [.hour, .minute, .second]
    f.unitsStyle = .abbreviated
    return f.string(from: s) ?? ""
}

extension HKWorkoutActivityType {
    var name: String {
        switch self {
        case .cycling: "Cycling"
        case .running: "Running"
        case .walking: "Walking"
        case .hiking: "Hiking"
        case .swimming: "Swimming"
        default: "Workout (\(rawValue))"
        }
    }
}

// MARK: - Views

@main
struct WorkoutTrimApp: App {
    var body: some Scene { WindowGroup { WorkoutList() } }
}

struct WorkoutList: View {
    @State private var workouts: [HKWorkout] = []
    @State private var error: String?

    var body: some View {
        NavigationStack {
            List {
                if let error { Text(error).foregroundStyle(.red) }
                ForEach(workouts, id: \.uuid) { w in
                    NavigationLink(value: w) {
                        VStack(alignment: .leading) {
                            Text("\(w.workoutActivityType.name) · \(w.sourceRevision.source.name)").font(.headline)
                            Text(w.startDate.formatted(date: .abbreviated, time: .shortened))
                            Text(durationText(w.duration)).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Workouts")
            .navigationDestination(for: HKWorkout.self) { TrimView(workout: $0) }
            .refreshable { await reload() }
            .task { await reload() }
            #if targetEnvironment(simulator)
            .toolbar { Button("Add demo ride") { Task { await addDemo(); await reload() } } }
            #endif
        }
    }

    func reload() async {
        do {
            try await requestAuth()
            workouts = try await loadWorkouts()
            error = nil
        } catch { self.error = error.localizedDescription }
    }

    #if targetEnvironment(simulator)
    /// A 60 min ride at ~22 km/h followed by a 30 min drive at ~70 km/h, ending now.
    func addDemo() async {
        let start = Date.now.addingTimeInterval(-90 * 60)
        var lat = 37.77, lon = -122.45
        var locs: [CLLocation] = []
        var samples: [HKQuantitySample] = []
        for sec in stride(from: 0, to: 90 * 60, by: 5) {
            let t = start.addingTimeInterval(Double(sec))
            let speed = sec < 60 * 60 ? 6.0 + Double.random(in: -1...1) : 19.0 + Double.random(in: -2...2)
            lon += speed * 5 / 88_000
            locs.append(CLLocation(coordinate: .init(latitude: lat, longitude: lon), altitude: 10,
                                   horizontalAccuracy: 5, verticalAccuracy: 5, course: 90, speed: speed, timestamp: t))
            if sec % 60 == 0 {
                let e = t.addingTimeInterval(60)
                samples.append(HKQuantitySample(type: HKQuantityType(.distanceCycling), quantity: .init(unit: .meter(), doubleValue: speed * 60), start: t, end: e))
                samples.append(HKQuantitySample(type: HKQuantityType(.activeEnergyBurned), quantity: .init(unit: .kilocalorie(), doubleValue: sec < 3600 ? 9 : 1.5), start: t, end: e))
                samples.append(HKQuantitySample(type: HKQuantityType(.heartRate), quantity: .init(unit: .count().unitDivided(by: .minute()), doubleValue: sec < 3600 ? 140 : 80), start: t, end: t))
            }
        }
        do {
            try await saveWorkout(activity: .cycling, indoor: false, start: start, end: start.addingTimeInterval(90 * 60),
                                  samples: samples, route: locs, metadata: [HKMetadataKeyIndoorWorkout: false])
        } catch { self.error = error.localizedDescription }
    }
    #endif
}

struct TrimView: View {
    let workout: HKWorkout
    @State private var route: [CLLocation] = []
    @State private var samples: [HKQuantitySample] = []
    @State private var cutOffset: TimeInterval = 0   // seconds after start
    @State private var loading = true
    @State private var status: String?
    @State private var saving = false
    @State private var saved = false

    var cut: Date { workout.startDate.addingTimeInterval(cutOffset) }
    var keptRoute: [CLLocation] { route.filter { $0.timestamp <= cut } }
    var keptSamples: [HKQuantitySample] { samples.filter { $0.endDate <= cut } }

    func sum(_ id: HKQuantityTypeIdentifier, _ unit: HKUnit, in s: [HKQuantitySample]) -> Double {
        s.filter { $0.quantityType == HKQuantityType(id) }.reduce(0) { $0 + $1.quantity.doubleValue(for: unit) }
    }

    /// Speed points for the chart, downsampled to ~400.
    var speedPoints: [(Date, Double)] {
        let valid = route.filter { $0.speed >= 0 }
        let step = max(1, valid.count / 400)
        let factor = usUnits ? 2.23694 : 3.6
        return stride(from: 0, to: valid.count, by: step).map { (valid[$0].timestamp, valid[$0].speed * factor) }
    }

    var body: some View {
        Form {
            if loading { ProgressView() }
            Section {
                if !route.isEmpty {
                    Chart {
                        ForEach(speedPoints, id: \.0) { p in
                            LineMark(x: .value("Time", p.0), y: .value("Speed", p.1), series: .value("Part", p.0 <= cut ? "Kept" : "Cut"))
                                .foregroundStyle(by: .value("Part", p.0 <= cut ? "Kept" : "Cut"))
                        }
                        RuleMark(x: .value("Cut", cut)).foregroundStyle(.red)
                    }
                    .chartForegroundStyleScale(["Kept": Color.green, "Cut": Color.gray])
                    .chartLegend(.hidden)
                    .chartOverlay { proxy in
                        GeometryReader { geo in
                            Rectangle().fill(.clear).contentShape(Rectangle())
                                .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                                    guard let plot = proxy.plotFrame else { return }
                                    let x = v.location.x - geo[plot].origin.x
                                    if let d: Date = proxy.value(atX: x) {
                                        cutOffset = min(max(60, (d.timeIntervalSince(workout.startDate) / 10).rounded() * 10), workout.duration)
                                    }
                                })
                        }
                    }
                    .frame(height: 160)
                }
                Slider(value: $cutOffset, in: 60...max(61, workout.duration), step: 10)
                Stepper("End at \(cut.formatted(date: .omitted, time: .standard))", value: $cutOffset,
                        in: 60...max(61, workout.duration), step: 10)
            } header: {
                Text(route.isEmpty ? "New end" : "Speed (\(usUnits ? "mph" : "km/h")) · drag to set the new end")
            }
            Section("Trimmed workout") {
                LabeledContent("Duration", value: "\(durationText(cutOffset)) (was \(durationText(workout.duration)))")
                LabeledContent("Distance", value: distanceText(
                    sum(.distanceCycling, .meter(), in: keptSamples) + sum(.distanceWalkingRunning, .meter(), in: keptSamples)))
                LabeledContent("Active energy", value: String(format: "%.0f kcal", sum(.activeEnergyBurned, .kilocalorie(), in: keptSamples)))
                LabeledContent("Route points kept", value: "\(keptRoute.count) of \(route.count)")
                LabeledContent("Samples kept", value: "\(keptSamples.count) of \(samples.count)")
            }
            Section {
                Button(saving ? "Saving…" : "Save trimmed copy") { Task { await save() } }
                    .disabled(loading || saving || saved)
                if let status { Text(status) }
                if saved, let url = URL(string: "x-apple-health://") { Link("Open Health", destination: url) }
            } footer: {
                Text("HealthKit doesn't let one app edit or delete another app's workout, so this saves a new copy ending at the time above. Delete the original yourself afterwards in the Fitness or Health app.")
            }
            if !route.isEmpty {
                Section("Route (green = kept)") {
                    Map {
                        MapPolyline(coordinates: route.filter { $0.timestamp > cut }.map(\.coordinate)).stroke(.gray, lineWidth: 3)
                        MapPolyline(coordinates: keptRoute.map(\.coordinate)).stroke(.green, lineWidth: 4)
                        if let last = keptRoute.last { Marker("End", coordinate: last.coordinate).tint(.red) }
                    }
                    .id(cutOffset)  // MapPolyline doesn't redraw when its coordinates change
                    .frame(height: 260)
                }
            }
            Section("Original") {
                LabeledContent("Source", value: workout.sourceRevision.source.name)
                LabeledContent("Start", value: workout.startDate.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("End", value: workout.endDate.formatted(date: .omitted, time: .shortened))
            }
        }
        .navigationTitle(workout.workoutActivityType.name)
        .task {
            cutOffset = workout.duration
            do {
                route = try await loadRoute(for: workout)
                samples = try await loadSamples(for: workout)
            } catch { status = error.localizedDescription }
            loading = false
        }
    }

    func save() async {
        saving = true
        defer { saving = false }
        var meta = (workout.metadata ?? [:]).filter { !$0.key.hasPrefix("_") }
        meta[HKMetadataKeySyncIdentifier] = nil
        meta[HKMetadataKeySyncVersion] = nil
        meta[HKMetadataKeyAverageSpeed] = nil
        meta[HKMetadataKeyMaximumSpeed] = nil
        meta["WorkoutTrimOriginalUUID"] = workout.uuid.uuidString
        let indoor = workout.metadata?[HKMetadataKeyIndoorWorkout] as? Bool ?? false
        do {
            let w = try await saveWorkout(activity: workout.workoutActivityType, indoor: indoor, start: workout.startDate, end: cut,
                                          samples: keptSamples, route: keptRoute, metadata: meta)
            saved = true
            status = "Saved: \(durationText(w.duration)), \(keptRoute.count) route points. Now delete the original \(workout.startDate.formatted(date: .omitted, time: .shortened)) workout in Fitness or Health."
        } catch { status = "Save failed: \(error.localizedDescription)" }
    }
}
