# Workout Trim

A one-off iPhone tool to cut the end off an Apple Health workout, for a cycling
workout that kept recording through the drive home.

HealthKit won't let one app edit or delete another app's workout. So this saves a
**new** workout ending at the chosen time, with copies of the original's samples
(distance, energy, heart rate, cadence, power, speed) and GPS route up to that point.
You then delete the original yourself in Fitness or Health.

The speed chart shows where the drive starts. Drag on it to set the new end.

## Build and install

```bash
xcodegen generate
xcodebuild -scheme WorkoutTrim -derivedDataPath DerivedData -destination 'generic/platform=iOS' -allowProvisioningUpdates build
xcrun devicectl device install app --device <iPhone UDID> DerivedData/Build/Products/Debug-iphoneos/WorkoutTrim.app
```

Signing needs an Apple account in Xcode → Settings → Accounts, because HealthKit
requires an explicit App ID. `xcrun devicectl list devices` shows the UDID.

In the simulator there's an **Add demo ride** button that saves a 60-minute ride
followed by a 30-minute drive to test against.

The icon comes from `scripts/make-icon.swift`.
