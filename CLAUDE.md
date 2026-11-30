# Workout Trim

An iPhone app that saves a trimmed copy of an Apple Health workout. See `README.md` for
what it is and why it works this way; `TASKS.md` is the live queue.

## Commands

- `xcodegen generate` after any `project.yml` change. `project.yml` is the source of
  truth; the `.xcodeproj` and `Sources/WorkoutTrim.entitlements` are generated and
  gitignored.
- Simulator build: `xcodebuild -scheme WorkoutTrim -derivedDataPath DerivedData -destination 'generic/platform=iOS Simulator' build`
- Device build: same with `-destination 'generic/platform=iOS' -allowProvisioningUpdates`.
  It needs the Apple account signed into Xcode, which a sandboxed shell can't see, so
  run it outside the sandbox.
- Check by hand in the simulator: **Add demo ride** (simulator-only button) saves a
  60 min ride plus a 30 min drive. Cut it at ~8:00 PM, save, then reopen the copy and
  check that its duration, distance, route points and samples match the kept part.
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

- `MapPolyline` doesn't redraw when its coordinates change, so the map has
  `.id(cutOffset)` to force a rebuild. Without it, the green "kept" line stays at
  full length.
- In Swift Charts, a per-point `.foregroundStyle` on one `LineMark` series colors
  the whole line. Kept and cut segments are separate series (`series:`).
- Taps on the chart before the route has loaded do nothing; the overlay only exists
  once there's a route.
