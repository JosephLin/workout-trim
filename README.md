# Workout Trim

A small iPhone tool to trim the start and end off an Apple Health workout, for a
cycling workout that kept recording through the drive home.

HealthKit won't let one app edit or delete another app's workout. So this saves a
**new** workout covering the range you choose, with copies of the original's samples
(distance, energy, heart rate, cadence, power, speed), GPS route, and pauses and laps
from that range. You then delete the original yourself in Fitness or Health.

<img src="docs/images/trim.png" alt="The trim screen: a speed chart with red lines at the new start and end, and the cut parts in grey" width="300">

The speed chart shows where the drive starts. Drag on it to move whichever edge, start
or end, is nearer.

This is a small personal project, provided as-is. No support is promised; issues and
pull requests may go unanswered.

## Build with your own Apple team

HealthKit needs an explicit App ID, so a build on a device needs a paid Apple Developer
account, or at least an Apple account signed in to Xcode → Settings → Accounts.

```bash
cp Config/Local.xcconfig.example Config/Local.xcconfig
# edit Config/Local.xcconfig: set DEVELOPMENT_TEAM and PRODUCT_BUNDLE_IDENTIFIER
xcodegen generate
xcodebuild -scheme WorkoutTrim -derivedDataPath DerivedData -destination 'generic/platform=iOS' -allowProvisioningUpdates build
xcrun devicectl device install app --device <iPhone UDID> DerivedData/Build/Products/Debug-iphoneos/WorkoutTrim.app
```

Use a bundle ID of your own, since the original is tied to the author's team.
`Config/Local.xcconfig` is gitignored, and the simulator builds without it.
`xcrun devicectl list devices` shows the UDID.

In the simulator there's an **Add demo ride** button that saves a 60-minute ride
(with a 5-minute pause and a 2-minute motion pause) followed by a 30-minute drive to
test against.

The icon comes from `scripts/make-icon.swift`.

## License

[MIT](LICENSE) © 2026 Joseph Lin
