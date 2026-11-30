import Foundation

// What a trimmed copy keeps for a given cut. Foundation only, no HealthKit, so the unit
// tests compile this file on its own. The app maps HealthKit objects to these types and
// back by index.

/// A quantity sample, reduced to what trimming needs.
struct TrimSample: Equatable {
    enum Kind { case distance, activeEnergy, other }
    var kind: Kind
    var start: Date
    var end: Date
    /// Meters for distance, kilocalories for active energy; ignored otherwise.
    var value: Double
}

/// A workout event, reduced to what trimming needs.
struct TrimEvent: Equatable {
    enum Kind { case pause, resume, motionPaused, motionResumed, lap, segment, marker, other }
    var kind: Kind
    var interval: DateInterval
}

/// An event the copy keeps: its index in the input and its (possibly clipped) interval.
struct KeptEvent: Equatable {
    var index: Int
    var interval: DateInterval
}

/// The parts of a workout kept when it's trimmed to run from `start` to `end`.
struct TrimPlan: Equatable {
    /// Indices of samples that lie wholly inside the range. Samples that straddle either
    /// edge are dropped.
    var samples: [Int]
    /// Indices of route points inside the range, edges included.
    var route: [Int]
    /// Events that overlap the range, clipped to it. Point events count if they fall in
    /// [start, end). Events of kind `.other` (e.g. pause-or-resume requests) are dropped.
    /// If the workout is paused at `start` (a pause before it, its resume after), that
    /// pause is moved to `start` so the copy begins paused; the same goes for a motion pause.
    var events: [KeptEvent]
    /// Time from start to end minus time between pause and resume events. This is what
    /// HKWorkoutBuilder reports as the saved copy's duration. It ignores motion pauses:
    /// measured in the simulator, a 90 min workout with a 5 min pause and a 2 min motion
    /// pause saves as 85 min.
    var movingTime: TimeInterval
    /// Meters, from kept distance samples.
    var distance: Double
    /// Kilocalories, from kept active-energy samples.
    var activeEnergy: Double

    init(start: Date, end: Date, samples: [TrimSample], routeTimes: [Date], events: [TrimEvent]) {
        self.samples = samples.indices.filter { samples[$0].start >= start && samples[$0].end <= end }
        route = routeTimes.indices.filter { routeTimes[$0] >= start && routeTimes[$0] <= end }

        // Pause state carried in from before the start: the last pause (or motion pause)
        // before it, if no resume followed before the start.
        var openPause: Int?, openMotionPause: Int?
        for i in events.indices.sorted(by: { events[$0].interval.start < events[$1].interval.start })
        where events[i].interval.start < start {
            switch events[i].kind {
            case .pause: openPause = i
            case .resume: openPause = nil
            case .motionPaused: openMotionPause = i
            case .motionResumed: openMotionPause = nil
            default: break
            }
        }
        let carried = [openPause, openMotionPause].compactMap { $0 }
            .map { KeptEvent(index: $0, interval: DateInterval(start: start, duration: 0)) }
        let inRange = events.indices.compactMap { i -> KeptEvent? in
            let e = events[i], iv = e.interval
            guard e.kind != .other, iv.start < end,
                  iv.start >= start || iv.end > start else { return nil }
            return KeptEvent(index: i, interval: DateInterval(start: max(iv.start, start), end: min(iv.end, end)))
        }
        // Chronological, carried pauses first among events at the same time.
        self.events = (carried + inRange).enumerated()
            .sorted { ($0.element.interval.start, $0.offset) < ($1.element.interval.start, $1.offset) }
            .map(\.element)
        distance = self.samples.map { samples[$0] }.filter { $0.kind == .distance }.reduce(0) { $0 + $1.value }
        activeEnergy = self.samples.map { samples[$0] }.filter { $0.kind == .activeEnergy }.reduce(0) { $0 + $1.value }

        var paused = false, last = start, moving: TimeInterval = 0
        for t in self.events where [.pause, .resume].contains(events[t.index].kind) {
            if !paused { moving += t.interval.start.timeIntervalSince(last) }
            last = t.interval.start
            paused = events[t.index].kind == .pause
        }
        if !paused { moving += max(0, end.timeIntervalSince(last)) }
        movingTime = moving
    }
}
