# Releasing: App Store Connect and Xcode Cloud

How a build of Workout Trim gets to App Store Connect: what exists on Apple's side,
what the repo contributes, and the one step that only works from Xcode. Modeled on
solarigraph's `docs/release.md` (set up there 6 Sep 2026); see that file for the
measurements behind the rules below.

Shipping is `git push origin main:release`. Xcode Cloud archives, signs in the
cloud and uploads. `scripts/archive.sh` remains the local fallback.

## What exists on Apple's side

| Thing | Value |
| --- | --- |
| Team | `V4J6375GP4` |
| App ID | `com.josephlin.WorkoutTrim`, registered by Xcode during automatic signing; HealthKit on |
| ASC app | **Workout Trim**, Apple ID **6841179245**, SKU `workouttrim`, iOS, primary language English (U.S.). Created 30 Nov 2026 from the web |
| State | iOS 1.0 *Prepare for Submission* |
| Release workflow | none yet; to be created in Xcode (below) |

## What the repo contributes

- **`ci_scripts/ci_post_clone.sh`.** `WorkoutTrim.xcodeproj` is gitignored, so a
  cloud clone has nothing to build until this installs xcodegen and runs
  `xcodegen generate`. Apple looks for `ci_scripts/` next to the project, which is
  the repo root here.
- **Signing from environment variables.** The team and bundle ID live in the
  gitignored `Config/Local.xcconfig`, not `project.yml`, so forks build with their
  own. The script rebuilds `Local.xcconfig` when the workflow sets both
  `DEVELOPMENT_TEAM` and `PRODUCT_BUNDLE_IDENTIFIER`; with neither, it writes
  nothing and the build falls back to the neutral defaults in
  `Config/Signing.xcconfig` (simulator only). Don't move them into `project.yml`.
- **A shared scheme.** The `scheme:` block on the `WorkoutTrim` target makes
  xcodegen write `xcshareddata/xcschemes/WorkoutTrim.xcscheme`, whose Archive
  action uses Release. Without it Xcode Cloud has no scheme to archive.

## A workflow can only be created in Xcode

Open the generated project → **Product → Xcode Cloud → Create Workflow**, pick the
app, and grant access to `JosephLin/workout-trim` when GitHub asks. The App Store
Connect web UI has no way to do that GitHub handshake, and its workflow editor
lists no schemes until a cloud build has run (the scheme only exists after
`ci_post_clone.sh`). Editing a workflow in the web UI afterwards is fine.

**Deleting a workflow in the web UI loses the GitHub grant**, and a workflow
rebuilt there looks complete but never runs. Rename and repoint Xcode's default
workflow instead of deleting it.

The editor may warn that the scheme can't be found in the repository. That's
expected before the first build.

## The Release workflow

| Setting | Value |
| --- | --- |
| Start condition | Branch Changes, branch `release` |
| Action | Archive, platform iOS, scheme `WorkoutTrim` |
| Distribution Preparation | **App Store Connect** |
| Environment variables | `DEVELOPMENT_TEAM` = `V4J6375GP4`, `PRODUCT_BUNDLE_IDENTIFIER` = `com.josephlin.WorkoutTrim` (neither is secret) |

**Distribution Preparation defaults to None**, which archives, goes green and
uploads nothing. If a build succeeds and nothing reaches TestFlight, check this
first.

`release` shows a warning in the editor until the branch exists on GitHub. It's
advisory.

## Shipping

```bash
git push origin main:release
```

It fails if `release` isn't a fast-forward of `main`. `git log release..main` is
what's merged but not shipped. A manual run: Manage Workflows → ••• → Start Build.

## The build number belongs to Xcode Cloud

Xcode Cloud stamps its own counter onto `CFBundleVersion`; `CURRENT_PROJECT_VERSION`
in `project.yml` only governs a local archive. Don't bump it for a cloud release.
App Store Connect requires the (version, build) pair to be unique, not rising, and
a failed build still uses up its number. `MARKETING_VERSION` is the lever. If
`scripts/archive.sh` is ever used after cloud builds, check App Store Connect for
the highest build number first.
