# Workout Trim

An iPhone app that saves a trimmed copy of an Apple Health workout. See `README.md` for
what it is and why it works this way; `TASKS.md` is the live queue.

## Commands

- `xcodegen generate` after any `project.yml` change. `project.yml` is the source of
  truth; the `.xcodeproj` and `Sources/WorkoutTrim.entitlements` are generated and
  gitignored.
- Simulator build: `xcodebuild -scheme WorkoutTrim -derivedDataPath DerivedData -destination 'generic/platform=iOS Simulator' build`
- Unit tests: `xcodebuild test -scheme WorkoutTrim -derivedDataPath DerivedData -destination 'id=<simulator UDID>'`.
  They compile `Sources/Trim.swift` (the trim logic, no HealthKit) on its own.
- Device build: same as the simulator build with `-destination 'generic/platform=iOS' -allowProvisioningUpdates`.
  It needs a `Config/Local.xcconfig` (gitignored; copy the `.example`) with a team and
  bundle ID, and the Apple account signed into Xcode, which a sandboxed shell can't
  see, so run it outside the sandbox. Signing lives only in `Config/`, never in
  `project.yml`, so forks can override it.
- App Store build: `scripts/archive.sh` (outside the sandbox, Apple account signed into
  Xcode) archives and exports an upload-ready `.ipa` to `data/out/archive/`. It uploads
  nothing. Version and build number are in `project.yml`; bump the build per local upload
  (cloud builds number themselves).
- Release: `git push origin main:release` makes Xcode Cloud archive and upload
  (`ci_scripts/ci_post_clone.sh` generates the project and signing). Setup, the
  workflow settings and the build number: `docs/release.md`. `scripts/archive.sh`
  is the local fallback.
- App Store listing, screenshot steps and the submit checklist: `docs/app-store.md`.
  Launch with `-screenshots` to hide the demo button; `scripts/no-alpha.swift` strips
  alpha from simulator screenshots.
- Check by hand in the simulator: **Add demo ride** (simulator-only button) saves a
  60 min ride (with a 5 min pause at 20:00 and a 2 min motion pause at 40:00) plus a
  30 min drive. Trim it to 5:00–60:00, save, then reopen the copy and check that its
  duration is 50 min and its start, distance, route points, samples and events match
  the kept part.
- Never install to Joseph's devices; give him the `xcrun devicectl device install app`
  command instead.

## Invariants

- HealthKit won't let an app edit or delete another app's workout. The app only ever
  writes a **new** workout; it never deletes anything it didn't create.
- Nothing leaves the device: no network calls, analytics or iCloud. The privacy
  policy and the App Store privacy label ("Data Not Collected") depend on this.
- No SF Symbols in the app icon (the SF Symbols license forbids it). SF Symbols are
  fine inside the UI.
- `main` is the integration branch. Work lands by PR from here on, because this is
  heading to the App Store.

## Verified findings — don't "fix" these

- `MapPolyline` doesn't redraw when its coordinates change, so the polylines sit in a
  `ForEach` keyed on `[startOffset, endOffset]`, which rebuilds only them. Don't put
  `.id` on the whole `Map`: that reloads the tiles on every drag step (simulator,
  2026-11-30: 5 of 13 frames mid-drag were a blank grid; 0 of 41 with the `ForEach`).
  The camera is fixed to the whole route (`initialPosition`, 25% margin), and the
  `Marker`s move on their own.
- In Swift Charts, a per-point `.foregroundStyle` on one `LineMark` series colors
  the whole line. Kept and cut segments are separate series (`series:`), and the two
  cut parts are separate too, or the grey line jumps across the kept part.
- Taps on the chart before the route has loaded do nothing; the overlay only exists
  once there's a route.
- The route map is non-interactive (`interactionModes: []`, `.allowsHitTesting(false)`)
  because it sits right under the chart and would otherwise swallow scroll gestures.
- HKWorkoutBuilder's duration subtracts pause/resume but not motionPaused/motionResumed
  (simulator, 2026-11-29: 90 min with a 5 min pause and a 2 min motion pause saved as
  85 min). `TrimPlan.movingTime` matches that; the copy still gets the motion events.
- A copy may start or end paused (an edge between a pause and its resume); HealthKit
  accepts both. A start inside a pause gets that pause moved to the new start.
