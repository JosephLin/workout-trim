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

/// Saves a new workout covering [start, end] with copies of the given samples, events and route points.
/// The builder works out the duration from the pause and resume events.
@discardableResult
func saveWorkout(activity: HKWorkoutActivityType, indoor: Bool, start: Date, end: Date,
                 samples: [HKQuantitySample], events: [HKWorkoutEvent], route: [CLLocation],
                 metadata: [String: Any]) async throws -> HKWorkout {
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
    if !events.isEmpty {
        do { try await builder.addWorkoutEvents(events) }
        catch {
            // Retry without event metadata rather than lose the pauses.
            try await builder.addWorkoutEvents(events.map { HKWorkoutEvent(type: $0.type, dateInterval: $0.dateInterval, metadata: nil) })
        }
    }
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

// MARK: - HealthKit ↔ trim logic

extension TrimSample {
    init(_ s: HKQuantitySample) {
        switch s.quantityType {
        case HKQuantityType(.distanceCycling), HKQuantityType(.distanceWalkingRunning):
            self.init(kind: .distance, start: s.startDate, end: s.endDate, value: s.quantity.doubleValue(for: .meter()))
        case HKQuantityType(.activeEnergyBurned):
            self.init(kind: .activeEnergy, start: s.startDate, end: s.endDate, value: s.quantity.doubleValue(for: .kilocalorie()))
        default:
            self.init(kind: .other, start: s.startDate, end: s.endDate, value: 0)
        }
    }
}

extension TrimEvent {
    init(_ e: HKWorkoutEvent) {
        let kind: Kind = switch e.type {
        case .pause: .pause
        case .resume: .resume
        case .motionPaused: .motionPaused
        case .motionResumed: .motionResumed
        case .lap: .lap
        case .segment: .segment
        case .marker: .marker
        case .pauseOrResumeRequest: .other
        @unknown default: .other
        }
        self.init(kind: kind, interval: e.dateInterval)
    }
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
            // `-screenshots` hides the button for App Store screenshots (see docs/app-store.md).
            .toolbar {
                if !ProcessInfo.processInfo.arguments.contains("-screenshots") {
                    Button("Add demo ride") { Task { await addDemo(); await reload() } }
                }
            }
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
    /// A 60 min ride at ~22 km/h followed by a 30 min drive at ~70 km/h, ending now. The ride
    /// has a 5 min pause (20:00–25:00) and a 2 min motion pause (40:00–42:00), with no route
    /// points or samples during either, and the workout has three 30 min laps.
    func addDemo() async {
        let start = Date.now.addingTimeInterval(-90 * 60)
        func at(_ sec: Int) -> Date { start.addingTimeInterval(Double(sec)) }
        let pauses = [1200..<1500, 2400..<2520]
        let events = [
            HKWorkoutEvent(type: .pause, dateInterval: DateInterval(start: at(1200), duration: 0), metadata: nil),
            HKWorkoutEvent(type: .resume, dateInterval: DateInterval(start: at(1500), duration: 0), metadata: nil),
            HKWorkoutEvent(type: .motionPaused, dateInterval: DateInterval(start: at(2400), duration: 0), metadata: nil),
            HKWorkoutEvent(type: .motionResumed, dateInterval: DateInterval(start: at(2520), duration: 0), metadata: nil),
        ] + [0, 1800, 3600].map {
            HKWorkoutEvent(type: .lap, dateInterval: DateInterval(start: at($0), duration: 1800), metadata: nil)
        }
        var lat = 37.77, lon = -122.45
        var locs: [CLLocation] = []
        var samples: [HKQuantitySample] = []
        for sec in stride(from: 0, to: 90 * 60, by: 5) where !pauses.contains(where: { $0.contains(sec) }) {
            let t = at(sec)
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
                                  samples: samples, events: events, route: locs, metadata: [HKMetadataKeyIndoorWorkout: false])
        } catch { self.error = error.localizedDescription }
    }
    #endif
}

struct TrimView: View {
    let workout: HKWorkout
    @State private var route: [CLLocation] = []
    @State private var samples: [HKQuantitySample] = []
    @State private var trimSamples: [TrimSample] = []
    // Seconds after the original's start, including paused time.
    @State private var startOffset: TimeInterval = 0
    @State private var endOffset: TimeInterval = 0
    private enum TrimEdge { case start, end }
    @State private var dragEdge: TrimEdge?   // the edge a chart drag is moving
    @State private var loading = true
    @State private var status: String?
    @State private var saving = false
    @State private var saved = false

    var events: [HKWorkoutEvent] { workout.workoutEvents ?? [] }
    /// Start to end, including paused time. `workout.duration` excludes it.
    var elapsed: TimeInterval { workout.endDate.timeIntervalSince(workout.startDate) }
    var newStart: Date { workout.startDate.addingTimeInterval(startOffset) }
    var newEnd: Date { workout.startDate.addingTimeInterval(endOffset) }
    /// The end stays at least 60 s after the start; each binding clamps the edge it moves.
    var startBinding: Binding<TimeInterval> {
        Binding(get: { startOffset }, set: { startOffset = min(max(0, $0), endOffset - 60) })
    }
    var endBinding: Binding<TimeInterval> {
        Binding(get: { endOffset }, set: { endOffset = max(min(elapsed, $0), startOffset + 60) })
    }
    var plan: TrimPlan {
        TrimPlan(start: newStart, end: newEnd, samples: trimSamples, routeTimes: route.map(\.timestamp),
                 events: events.map(TrimEvent.init))
    }
    func part(_ t: Date) -> String { t < newStart ? "Before" : t > newEnd ? "After" : "Kept" }
    var keptRoute: [CLLocation] { plan.route.map { route[$0] } }
    /// The whole route's bounds plus a margin, for the map's fixed camera.
    var routeRect: MKMapRect {
        let r = route.reduce(MKMapRect.null) { $0.union(MKMapRect(origin: MKMapPoint($1.coordinate), size: MKMapSize())) }
        let pad = max(r.width, r.height) * 0.25
        return r.insetBy(dx: -pad, dy: -pad)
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
                            LineMark(x: .value("Time", p.0), y: .value("Speed", p.1), series: .value("Part", part(p.0)))
                                .foregroundStyle(by: .value("Part", part(p.0)))
                        }
                        RuleMark(x: .value("Start", newStart)).foregroundStyle(.red)
                        RuleMark(x: .value("End", newEnd)).foregroundStyle(.red)
                    }
                    // Before and After are separate series so the grey line doesn't jump the kept part.
                    .chartForegroundStyleScale(["Kept": Color.green, "Before": Color.gray, "After": Color.gray])
                    .chartLegend(.hidden)
                    .chartOverlay { proxy in
                        GeometryReader { geo in
                            Rectangle().fill(.clear).contentShape(Rectangle())
                                .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                                    guard let plot = proxy.plotFrame,
                                          let d: Date = proxy.value(atX: v.location.x - geo[plot].origin.x) else { return }
                                    let offset = (d.timeIntervalSince(workout.startDate) / 10).rounded() * 10
                                    // A drag moves whichever edge was nearer where it began.
                                    if dragEdge == nil {
                                        dragEdge = abs(offset - startOffset) < abs(offset - endOffset) ? .start : .end
                                    }
                                    if dragEdge == .start { startBinding.wrappedValue = offset } else { endBinding.wrappedValue = offset }
                                }.onEnded { _ in dragEdge = nil })
                        }
                    }
                    .frame(height: 160)
                }
                // With a route, the chart's red lines are the coarse control; without one,
                // sliders stand in for it.
                if route.isEmpty { Slider(value: startBinding, in: 0...max(1, elapsed - 60), step: 10) }
                Stepper("Start at \(newStart.formatted(date: .omitted, time: .standard))", value: startBinding,
                        in: 0...max(1, elapsed - 60), step: 10)
                if route.isEmpty { Slider(value: endBinding, in: 60...max(61, elapsed), step: 10) }
                Stepper("End at \(newEnd.formatted(date: .omitted, time: .standard))", value: endBinding,
                        in: 60...max(61, elapsed), step: 10)
            } header: {
                Text(route.isEmpty ? "New start and end" : "Speed (\(usUnits ? "mph" : "km/h")) · drag the red lines to move the start or end")
            }
            if !route.isEmpty {
                Section("Route (green = kept)") {
                    // Not interactive, so a drag that starts on the map scrolls the page.
                    // The camera is set once to the whole route, so it doesn't move while the lines are dragged.
                    Map(initialPosition: .rect(routeRect), interactionModes: []) {
                        // MapPolyline doesn't redraw when its coordinates change, so the polylines are
                        // keyed on the offsets: only they rebuild, not the whole map.
                        ForEach([[startOffset, endOffset]], id: \.self) { _ in
                            MapPolyline(coordinates: route.filter { $0.timestamp < newStart }.map(\.coordinate)).stroke(.gray, lineWidth: 3)
                            MapPolyline(coordinates: route.filter { $0.timestamp > newEnd }.map(\.coordinate)).stroke(.gray, lineWidth: 3)
                            MapPolyline(coordinates: keptRoute.map(\.coordinate)).stroke(.green, lineWidth: 4)
                        }
                        if let first = keptRoute.first { Marker("Start", coordinate: first.coordinate).tint(.green) }
                        if let last = keptRoute.last { Marker("End", coordinate: last.coordinate).tint(.red) }
                    }
                    .allowsHitTesting(false)
                    .frame(height: 260)
                }
            }
            let plan = self.plan
            Section("Trimmed workout") {
                LabeledContent("Duration", value: "\(durationText(plan.movingTime)) (was \(durationText(workout.duration)))")
                LabeledContent("Distance", value: distanceText(plan.distance))
                LabeledContent("Active energy", value: String(format: "%.0f kcal", plan.activeEnergy))
                LabeledContent("Route points kept", value: "\(plan.route.count) of \(route.count)")
                LabeledContent("Samples kept", value: "\(plan.samples.count) of \(samples.count)")
                LabeledContent("Events kept", value: "\(plan.events.count) of \(events.count)")
            }
            Section {
                Button(saving ? "Saving…" : "Save trimmed copy") { Task { await save() } }
                    .disabled(loading || saving || saved)
                if let status { Text(status) }
                if saved, let url = URL(string: "x-apple-health://") { Link("Open Health", destination: url) }
            } footer: {
                Text("HealthKit doesn't let one app edit or delete another app's workout, so this saves a new copy covering the times above. Delete the original yourself afterwards in the Fitness or Health app.")
            }
            Section("Original") {
                LabeledContent("Source", value: workout.sourceRevision.source.name)
                LabeledContent("Start", value: workout.startDate.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("End", value: workout.endDate.formatted(date: .omitted, time: .shortened))
            }
        }
        .navigationTitle(workout.workoutActivityType.name)
        .task {
            endOffset = elapsed
            do {
                route = try await loadRoute(for: workout)
                samples = try await loadSamples(for: workout)
                trimSamples = samples.map(TrimSample.init)
            } catch { status = error.localizedDescription }
            loading = false
        }
    }

    func save() async {
        saving = true
        defer { saving = false }
        var meta = (workout.metadata ?? [:]).filter { !$0.key.hasPrefix("_") }
        // Drop sync IDs, and whole-workout totals and averages that would be wrong for the
        // trimmed part (Fitness shows the elevation keys as the workout's elevation gain).
        for key in [HKMetadataKeySyncIdentifier, HKMetadataKeySyncVersion,
                    HKMetadataKeyAverageSpeed, HKMetadataKeyMaximumSpeed, HKMetadataKeyAverageMETs,
                    HKMetadataKeyElevationAscended, HKMetadataKeyElevationDescended] {
            meta[key] = nil
        }
        meta["WorkoutTrimOriginalUUID"] = workout.uuid.uuidString
        let indoor = workout.metadata?[HKMetadataKeyIndoorWorkout] as? Bool ?? false
        let plan = self.plan
        let keptEvents = plan.events.map {
            HKWorkoutEvent(type: events[$0.index].type, dateInterval: $0.interval,
                           metadata: events[$0.index].metadata?.filter { !$0.key.hasPrefix("_") })
        }
        do {
            let w = try await saveWorkout(activity: workout.workoutActivityType, indoor: indoor, start: newStart, end: newEnd,
                                          samples: plan.samples.map { samples[$0] }, events: keptEvents,
                                          route: keptRoute, metadata: meta)
            saved = true
            status = "Saved: \(durationText(w.duration)), \(keptRoute.count) route points. Now delete the original \(workout.startDate.formatted(date: .omitted, time: .shortened)) workout in Fitness or Health."
        } catch { status = "Save failed: \(error.localizedDescription)" }
    }
}
