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
| State | iOS 1.0 *Prepare for Submission*; build **1.0 (2)** in TestFlight, *Ready to Submit* |
| Xcode Cloud | product id `1cf8f6bc-288a-4f70-894a-d6a23010b2dc`; repository `https://github.com/JosephLin/workout-trim.git`, project `WorkoutTrim.xcodeproj` |
| Release workflow | **Release**, id `63056439-36ED-45CB-BE11-72B54C494BFC`. Created by Joseph in Xcode on 30 Nov 2026, so the GitHub grant exists |
| TestFlight groups | none (internal testing has no groups) |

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

**Xcode's create flow doesn't set environment variables**, even when you mean to
add them there (30 Nov 2026). Check them in the workflow editor after creating a
workflow. Without them `ci_post_clone.sh` writes no `Local.xcconfig`, and the
archive fails at export with a code-signing error, "Exporting for App Store
Distribution failed" (build 1 below).

## The Release workflow

As configured and checked in App Store Connect on 30 Nov 2026:

| Setting | Value |
| --- | --- |
| Start conditions | Branch Changes, branch `release`; Manual Start, any branch |
| Action | Archive, platform iOS, scheme `WorkoutTrim` |
| Distribution Preparation | **App Store Connect** |
| Environment | latest Xcode (27.2) and macOS; Clean on |
| Environment variables | `DEVELOPMENT_TEAM` = `V4J6375GP4`, `PRODUCT_BUNDLE_IDENTIFIER` = `com.josephlin.WorkoutTrim` (neither is secret). Added in the web editor after creation |

**Distribution Preparation defaults to None**, which archives, goes green and
uploads nothing. If a build succeeds and nothing reaches TestFlight, check this
first.

## First builds: 30 Nov 2026

| Build | Trigger | Result |
| --- | --- | --- |
| 1 | Manual, `main` @ `4e9afc3`, started by Xcode on creation, before the variables existed | **Failed** after 1 min: code signing, "Exporting for App Store Distribution failed" |
| 2 | Push of `release` @ `62ff877` (`git push origin main:release`) | **Succeeded**: queued 35 s, ran 4 min, no warnings or errors |

Build 2 reached TestFlight as **1.0 (2)**, *Ready to Submit*, with no Missing
Compliance prompt, so `ITSAppUsesNonExemptEncryption = NO` works. The build counter
is per app, so failed build 1 used up number 1.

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
