import XCTest

// Hand-computed values for TrimPlan. Times are seconds after `t0`.
final class TrimPlanTests: XCTestCase {
    let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    func at(_ s: TimeInterval) -> Date { t0.addingTimeInterval(s) }
    func point(_ k: TrimEvent.Kind, _ s: TimeInterval) -> TrimEvent { TrimEvent(kind: k, interval: DateInterval(start: at(s), duration: 0)) }
    func span(_ k: TrimEvent.Kind, _ s: TimeInterval, _ e: TimeInterval) -> TrimEvent { TrimEvent(kind: k, interval: DateInterval(start: at(s), end: at(e))) }
    func plan(start: TimeInterval = 0, end: TimeInterval, samples: [TrimSample] = [], route: [TimeInterval] = [],
              events: [TrimEvent] = []) -> TrimPlan {
        TrimPlan(start: at(start), end: at(end), samples: samples, routeTimes: route.map(at), events: events)
    }

    func testNoEventsMovingTimeIsElapsed() {
        XCTAssertEqual(plan(end: 600).movingTime, 600)
    }

    func testPauseBeforeCutIsSubtracted() {
        // Pause 100–160 (60 s) inside a 600 s cut.
        let p = plan(end: 600, events: [point(.pause, 100), point(.resume, 160)])
        XCTAssertEqual(p.movingTime, 540)
        XCTAssertEqual(p.events.map(\.index), [0, 1])
    }

    func testCutDuringPauseKeepsPauseDropsResume() {
        // Paused at 100, cut at 130, resume at 160: moving time is the first 100 s.
        let p = plan(end: 130, events: [point(.pause, 100), point(.resume, 160)])
        XCTAssertEqual(p.movingTime, 100)
        XCTAssertEqual(p.events.map(\.index), [0])
    }

    func testPauseAfterCutIsDropped() {
        let p = plan(end: 90, events: [point(.pause, 100), point(.resume, 160)])
        XCTAssertEqual(p.movingTime, 90)
        XCTAssertEqual(p.events, [])
    }

    func testEventExactlyAtCutIsDropped() {
        let p = plan(end: 100, events: [point(.pause, 100), point(.resume, 160)])
        XCTAssertEqual(p.movingTime, 100)
        XCTAssertEqual(p.events, [])
    }

    func testMotionPausesDontStopTheClock() {
        // Matches HKWorkoutBuilder: only pause/resume count. Motion events are still copied.
        let p = plan(end: 400, events: [point(.motionPaused, 100), point(.motionResumed, 200)])
        XCTAssertEqual(p.movingTime, 400)
        XCTAssertEqual(p.events.map(\.index), [0, 1])
    }

    func testEventsOutOfOrderAreSorted() {
        let p = plan(end: 600, events: [point(.resume, 160), point(.pause, 100)])
        XCTAssertEqual(p.movingTime, 540)
        XCTAssertEqual(p.events.map(\.index), [1, 0])
    }

    func testIntervalEventsAreClippedOrDropped() {
        let events = [span(.lap, 0, 300), span(.lap, 300, 600), span(.segment, 0, 600), span(.lap, 600, 900)]
        let p = plan(end: 450, events: events)
        XCTAssertEqual(p.events, [
            KeptEvent(index: 0, interval: DateInterval(start: at(0), end: at(300))),
            KeptEvent(index: 2, interval: DateInterval(start: at(0), end: at(450))),
            KeptEvent(index: 1, interval: DateInterval(start: at(300), end: at(450))),
        ])
        XCTAssertEqual(p.movingTime, 450, "laps and segments don't pause the clock")
    }

    func testOtherEventsAreDropped() {
        let p = plan(end: 600, events: [point(.other, 100), point(.marker, 200)])
        XCTAssertEqual(p.events.map(\.index), [1])
    }

    func testSamplesThatEndAfterCutAreDropped() {
        let samples = [
            TrimSample(kind: .distance, start: at(0), end: at(60), value: 300),
            TrimSample(kind: .activeEnergy, start: at(0), end: at(60), value: 9),
            TrimSample(kind: .other, start: at(60), end: at(60), value: 0),        // heart rate, instant
            TrimSample(kind: .distance, start: at(60), end: at(120), value: 350),
            TrimSample(kind: .activeEnergy, start: at(60), end: at(120), value: 8),
            TrimSample(kind: .distance, start: at(120), end: at(180), value: 400), // straddles a 150 cut
        ]
        let p = plan(end: 150, samples: samples)
        XCTAssertEqual(p.samples, [0, 1, 2, 3, 4])
        XCTAssertEqual(p.distance, 650)
        XCTAssertEqual(p.activeEnergy, 17)
    }

    func testRoutePointsUpToAndIncludingCut() {
        let p = plan(end: 10, route: [0, 5, 10, 15, 20])
        XCTAssertEqual(p.route, [0, 1, 2])
    }

    func testDemoRideCutBeforeDrive() {
        // The simulator demo ride: 5 min pause at 20:00, 2 min motion pause at 40:00, laps
        // every 30 min, cut at 60:00 → 55 min moving, first two laps kept whole, third dropped.
        let events = [point(.pause, 1200), point(.resume, 1500), point(.motionPaused, 2400), point(.motionResumed, 2520),
                      span(.lap, 0, 1800), span(.lap, 1800, 3600), span(.lap, 3600, 5400)]
        let p = plan(end: 3600, events: events)
        XCTAssertEqual(p.movingTime, 55 * 60)
        XCTAssertEqual(p.events.map(\.index), [4, 0, 1, 5, 2, 3], "chronological")
    }

    // MARK: Trimming the start

    func testSamplesAndRouteOutsideRangeAreDropped() {
        let samples = [
            TrimSample(kind: .distance, start: at(0), end: at(60), value: 300),    // before start
            TrimSample(kind: .distance, start: at(60), end: at(120), value: 350),  // straddles 90
            TrimSample(kind: .distance, start: at(120), end: at(180), value: 400),
            TrimSample(kind: .other, start: at(90), end: at(90), value: 0),        // instant at start
            TrimSample(kind: .distance, start: at(180), end: at(240), value: 450), // straddles 200
        ]
        let p = plan(start: 90, end: 200, samples: samples, route: [80, 90, 100, 200, 205])
        XCTAssertEqual(p.samples, [2, 3])
        XCTAssertEqual(p.distance, 400)
        XCTAssertEqual(p.route, [1, 2, 3])
        XCTAssertEqual(p.movingTime, 110)
    }

    func testPauseBeforeStartIsDropped() {
        let p = plan(start: 200, end: 600, events: [point(.pause, 100), point(.resume, 160)])
        XCTAssertEqual(p.events, [])
        XCTAssertEqual(p.movingTime, 400)
    }

    func testStartDuringPauseCarriesThePauseToStart() {
        // Paused 100–160, start at 130: the copy starts paused and resumes at 160.
        // Moving time 130–600 minus 30 s paused = 440.
        let p = plan(start: 130, end: 600, events: [point(.pause, 100), point(.resume, 160)])
        XCTAssertEqual(p.events, [
            KeptEvent(index: 0, interval: DateInterval(start: at(130), duration: 0)),
            KeptEvent(index: 1, interval: DateInterval(start: at(160), duration: 0)),
        ])
        XCTAssertEqual(p.movingTime, 440)
    }

    func testStartDuringMotionPauseCarriesIt() {
        let p = plan(start: 130, end: 600, events: [point(.motionPaused, 100), point(.motionResumed, 160)])
        XCTAssertEqual(p.events.map(\.index), [0, 1])
        XCTAssertEqual(p.events[0].interval.start, at(130))
        XCTAssertEqual(p.movingTime, 470, "motion pauses don't stop the clock")
    }

    func testIntervalEventsAreClippedAtBothEdges() {
        let events = [span(.lap, 0, 300), span(.lap, 300, 600), span(.segment, 0, 600), span(.lap, 600, 900), point(.marker, 50)]
        let p = plan(start: 300, end: 450, events: events)
        XCTAssertEqual(p.events, [
            KeptEvent(index: 1, interval: DateInterval(start: at(300), end: at(450))),
            KeptEvent(index: 2, interval: DateInterval(start: at(300), end: at(450))),
        ], "the first lap ends exactly at the start, so it's dropped")
    }

    func testDemoRideTrimmedAtBothEnds() {
        // The demo ride trimmed to 5:00–60:00: 55 min elapsed minus the 5 min pause = 50 min.
        // Laps: the first is clipped to 5:00–30:00, the second kept whole, the third dropped.
        let events = [point(.pause, 1200), point(.resume, 1500), point(.motionPaused, 2400), point(.motionResumed, 2520),
                      span(.lap, 0, 1800), span(.lap, 1800, 3600), span(.lap, 3600, 5400)]
        let p = plan(start: 300, end: 3600, events: events)
        XCTAssertEqual(p.movingTime, 50 * 60)
        XCTAssertEqual(p.events.map(\.index), [4, 0, 1, 5, 2, 3])
        XCTAssertEqual(p.events[0].interval, DateInterval(start: at(300), end: at(1800)))
    }
}
