# Tasks

Main session is the only writer. Status comes from PRs.

Goal for this round (2026-11-29): open-source the repo (MIT), then ship v1 free on
the App Store. v1 is the smallest version that passes review and is correct for
strangers' workouts. Not in v1: deleting a copy from inside the app, multisport
workouts, effort score. Trimming the start was added to v1 at Joseph's request.

| # | Task | Area (files) | Status | Session | PR |
|---|------|--------------|--------|---------|----|
| 1 | v1 app fixes + trim start | `Sources/WorkoutTrimApp.swift`, `project.yml`, `Config/`, tests | done: merged | v1-app-fixes | #3 |
| 2 | App icon without SF Symbols | `scripts/make-icon.swift`, `Sources/Assets.xcassets/` | done: merged | app-icon | #2 |
| 3 | Open-source docs | `README.md`, `LICENSE`, `docs/images/` | done: merged | oss-docs | #1 |
| 4 | Make the repo public | GitHub settings | done: public 2026-11-29 | | |
| 5 | Privacy policy + support pages | `docs/` (GitHub Pages) | done: live at josephlin.github.io/workout-trim | privacy-pages | #4 |
| 6 | App Store listing + upload | App Store Connect | submitted 2026-11-30: 1.0 (2) Waiting for Review; automatic release; 174 countries (no China), Mac off | app-store-listing | #5 |
| 7 | Trim screen: drag-only lines, map moved up | `Sources/WorkoutTrimApp.swift`, `docs/app-store.md`, screenshots | done: merged | v1-app-fixes | #6 |
| 8 | Map stays put while dragging | `Sources/WorkoutTrimApp.swift` | done: merged, steady on device | v1-app-fixes | #7 |
| 9 | Xcode Cloud release workflow | `ci_scripts/`, `docs/release.md`, App Store Connect | done: build 2 green, 1.0 (2) Ready to Submit in TestFlight | xcode-cloud | #8, #9 |

## Details

1. **v1 app fixes.** Copy the original workout's events (pauses, laps, segments)
   that fall before the cut, so the copy's duration matches the original's
   (moving time, not elapsed). Add `ITSAppUsesNonExemptEncryption = NO`. Make the
   signing team overridable so forks can build. Move the trimming logic out of the
   view and unit-test it against hand-computed values. Also trim the start: the user
   picks a start and an end; the copy covers that range.
   Review: full, main model (writes health data).
2. **App icon.** Redraw the cyclist in the trim frame (current icon, variant 1) as
   our own vector shape, with no alpha channel. Show Joseph options; he picks.
   Review: main reads the diff.
3. **Open-source docs.** MIT `LICENSE`; README gets a simulator screenshot, a
   "provided as-is, no support promised" note, and how to build with your own
   team. Review: main reads the diff.
4. **Public.** Irreversible-ish (forks, caches), so Joseph does it himself.
5. **Pages.** Privacy policy: no data leaves the device. Support: GitHub Issues.
   Copy that makes claims about health data needs Joseph's approval.
6. **Listing.** Name, description, screenshots, App Privacy label "Data Not
   Collected", review note explaining that the copy is written at the user's
   request. Archive and upload; Joseph submits.

7. **Trim screen polish** (Joseph, 2026-11-30). The red lines are draggable, so drop
   the two sliders and change the hint to "drag the red lines…". Move the map up to
   right after the chart section, so the trim shows in a second view while dragging.
   Keep the ± steppers for fine-tuning; workouts without a route keep the sliders,
   since they have no chart. Update the listing text that mentions sliders and retake
   the screenshots before Joseph submits. Review: main reads the diff.

8. **Map stays put while dragging** (Joseph, 2026-11-30, on device). The whole map
   rebuilds on every drag step because of `.id([startOffset, endOffset])`, so it's
   mostly blank while you drag. Keep the map and its camera fixed (framing the whole
   route); only the start/end markers and the green/grey split should move.
   Review: main reads the diff, Joseph checks on device.

9. **Xcode Cloud** (Joseph, 2026-11-30), like solarigraph: `ci_post_clone.sh` installs
   xcodegen, writes `Config/Local.xcconfig` from workflow env vars (team, bundle ID),
   generates. Release workflow: branch `release` → Archive iOS → Distribution
   Preparation App Store Connect, so `git push origin main:release` ships. Main
   creates the ASC app record in Chrome; Joseph creates the first workflow in Xcode
   (the GitHub grant only happens there); main then edits it in ASC.
   Review: main reads the diff.

## Open questions

- `docs/app-store.md` is stale on screenshots: App Store Connect now requires the
  6.1"/6.3" set (1206 × 2622; copies in `data/out/app-store/screenshots-6.3/`), and
  the 6.9" set is optional. Vision Pro shows the iPhone app as compatible and is on;
  Joseph hasn't decided whether to keep it.

- Joseph's own ride: the original is deleted, so its pause events are gone. If the
  ride had pauses, the copy counts them as workout time. Possible fix: infer pauses
  from gaps in the copy's route and re-save it (the app may replace its own
  copies). Waiting on Joseph to decide.

- Review notes on #3, deferred (not v1 blockers): samples that straddle a cut are
  dropped, so long single-sample imports (Strava, Zwift, Peloton) trim to 0 distance;
  the end slider snaps to 10 s steps; motion-pause duration rule is unverified on
  real Watch data.

- App name: "Workout Trim" may be taken on the App Store; check when creating the
  listing (task 6).
