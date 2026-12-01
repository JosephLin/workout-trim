# Tasks

Main session is the only writer. Status comes from PRs. Shipped rounds are in
`ROADMAP.md` (v1.0 went live 2026-12-01).

No round is active. Nothing below is queued until Joseph picks it.

| # | Task | Area (files) | Status | Session | PR |
|---|------|--------------|--------|---------|----|

## Open questions

- Vision Pro shows the iPhone app as compatible and is on; Joseph hasn't decided
  whether to keep it (one toggle in App Store Connect).

- Joseph's own ride: the original is deleted, so its pause events are gone. If the
  ride had pauses, the copy counts them as workout time. Possible fix: infer pauses
  from gaps in the copy's route and re-save it (the app may replace its own
  copies). Waiting on Joseph to decide.

- Review notes on #3, deferred (not v1 blockers): samples that straddle a cut are
  dropped, so long single-sample imports (Strava, Zwift, Peloton) trim to 0 distance;
  the end slider snaps to 10 s steps; motion-pause duration rule is unverified on
  real Watch data.

- `docs/images/trim.png` in the README still shows the old sliders (before #6).

- iPhone Duo screenshots (1398 × 2034 outer, 2007 × 2853 inner) are required for
  updates submitted from April 2027 (see `docs/app-store.md`).
