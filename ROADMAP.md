# Roadmap

Dated history of what shipped. The live queue is `TASKS.md`.

## v1.0 — live on the App Store, 2026-12-01

Round 2026-11-29 → 2026-12-01: open-source the repo (MIT) and ship v1 free.
[App Store](https://apps.apple.com/us/app/workout-trim/id6841179245).

v1 is the smallest version that passes review and is correct for strangers'
workouts. Not in v1: deleting a copy from inside the app, multisport workouts,
effort score. Trimming the start was added at Joseph's request.

| Task | PR |
|------|----|
| v1 app fixes: copy pauses/laps so duration is moving time, `ITSAppUsesNonExemptEncryption = NO`, overridable signing, trim logic in `Trim.swift` with unit tests, trim the start | #3 |
| App icon redrawn as our own vector shape (no SF Symbols, no alpha) | #2 |
| Open-source docs: MIT `LICENSE`, README with screenshot and build-your-own-team steps | #1 |
| Repo made public (2026-11-29) | |
| Privacy policy and support pages on GitHub Pages | #4 |
| App Store listing, screenshots, upload-ready build | #5 |
| Trim screen: drag-only red lines, map moved under the chart | #6 |
| Map stays put while dragging; only markers and line colors move | #7 |
| Xcode Cloud Release workflow: `git push origin main:release` archives and uploads | #8, #9 |
| App Store docs match what was submitted (6.3" screenshots, 174 countries, automatic release) | #10 |

Submitted 2026-11-30 as 1.0 (2); approved and released automatically. Availability:
174 countries and regions (no China mainland), Mac off, Vision Pro on.
