# App Store listing

What to paste into App Store Connect for Workout Trim v1 (1.0). The listing
copy below needs Joseph's approval before it goes live. It is checked against the
code and the [privacy policy](https://josephlin.github.io/workout-trim/privacy.html)
(2026-11-29).

## Checklist for Joseph

1. **Create the app record.** App Store Connect → Apps → + → New App.
   - Platform: iOS. Name: see [Name](#name). Primary language: English (U.S.).
   - Bundle ID: `com.josephlin.WorkoutTrim`. It already exists in the developer
     portal, since Xcode registered it for device builds; pick it from the menu.
   - SKU: `workouttrim` (what the record uses). User access: Full Access.
2. **Paste the listing.** On the 1.0 version page: promotional text, description,
   keywords, support URL, copyright. Under App Information: subtitle, category,
   privacy policy URL. Under Pricing and Availability: Free, 174 countries and regions (see
   [App information](#app-information)).
3. **Upload the build.** Uploading is `git push origin main:release`: the Xcode
   Cloud Release workflow archives and sends the build to App Store Connect (see
   [release.md](release.md)). 1.0 (2) went up this way on 30 Nov 2026.

   **Fallback only**, if Xcode Cloud is unavailable. `scripts/archive.sh` and its
   output in `data/out/archive/` are not the normal path. Sign in at Xcode →
   Settings → Accounts, run `scripts/archive.sh`, which exports
   `data/out/archive/export/WorkoutTrim.ipa`, then either open
   `data/out/archive/WorkoutTrim.xcarchive` in Xcode's Organizer → **Distribute
   App** → **App Store Connect** → **Upload**, or drag the `.ipa` into Transporter
   and click **Deliver**. Set `CURRENT_PROJECT_VERSION` above the highest build
   number in App Store Connect first; cloud builds use up numbers too.

   The build shows up under TestFlight after processing, usually 10–30 minutes.
   Export compliance is already answered in the build
   (`ITSAppUsesNonExemptEncryption` = NO).
4. **Answer App Privacy.** See [App Privacy](#app-privacy): "Data Not Collected".
   Publish the answers.
5. **Answer the age rating.** See [Age rating](#age-rating). Expected result: 4+.
   If App Store Connect asks for regulated medical device status, answer that it
   isn't one.
6. **Attach screenshots.** App Store Connect required the 6.1"/6.3" iPhone set, not
   6.9". Drag `data/out/app-store/screenshots-6.3/*.png` (1206 × 2622) into that
   slot, in file-name order; App Store Connect uses it for all iPhone sizes. The
   6.9" set is optional and was not uploaded. See [Screenshots](#screenshots).
7. **Add the App Review note.** See [Note for App Review](#note-for-app-review). Sign-in
   required: no.
8. **Select the build, then Add for Review → Submit.** Release option: automatic
   release was chosen. 1.0 (2) was submitted on 30 Nov 2026.

## Name

`Workout Trim` (12 of 30 characters), matching the name on the home screen.

If it's taken, in order of preference:

1. `Workout Trim: Cut Extra Time` (28)
2. `Workout Trimmer` (15)
3. `Trim My Workout` (15)

The home-screen name (`CFBundleDisplayName`) stays "Workout Trim" either way.

## Subtitle

`Trim a workout's start and end` (30 of 30)

## Promotional text

(154 of 170)

```
Forgot to end a workout? Pick where it really started and ended, and Workout Trim saves a trimmed copy to Apple Health with its route, samples and pauses.
```

## Description

(1,399 of 4,000)

```
Forgot to end a workout? Workout Trim saves a trimmed copy of it to Apple Health, covering only the part you choose. It's for a ride that kept recording through the drive home, or a workout that ran on after you stopped.

HOW IT WORKS
• Pick a recent workout.
• Set a new start and end by dragging the red lines on the speed chart, then fine-tune them in 10-second steps. The map shows the part of the route you keep in green.
• Check the new duration, distance and active energy, then tap Save trimmed copy.

WHAT THE COPY KEEPS
From the range you keep, the copy gets the route; distance, active and resting energy, heart rate, cycling power, cadence and speed samples; and pauses and laps. Its duration counts the time you were moving, as the original's did.

WHY A COPY
Apple Health doesn't let one app edit or delete a workout another app saved, such as one from Apple Watch. So Workout Trim writes a new workout and never changes the original. When you're happy with the copy, delete the original yourself in the Fitness or Health app.

PRIVATE BY DESIGN
Workout Trim works entirely on your iPhone. It has no account, no analytics, no ads and no tracking, and the developer collects no data. It reads only the Apple Health data you allow, and writes to Apple Health only when you tap Save trimmed copy.

FREE AND OPEN SOURCE
No in-app purchases. The source code is public under the MIT license.
```

## Keywords

(89 of 100)

```
crop,cut,shorten,ride,cycling,bike,run,walk,route,gps,health,fitness,activity,forgot,stop
```

"Workout" and "Trim" are left out because the name already counts.

## App information

| Field | Value |
|---|---|
| Primary category | Health & Fitness |
| Secondary category | Utilities (optional) |
| Price | Free (no in-app purchases) |
| Availability | 174 countries and regions; China mainland excluded (it needs extra compliance information). Mac (Apple silicon) availability is off. Apple Vision Pro availability is on; undecided, so revisit it. |
| Copyright | `2026 Joseph Lin` (matches `LICENSE`) |
| Privacy policy URL | https://josephlin.github.io/workout-trim/privacy.html |
| Support URL | https://josephlin.github.io/workout-trim/support.html |
| Marketing URL | https://josephlin.github.io/workout-trim/ (optional) |
| Content rights | Does not contain, show or access third-party content |

## App Privacy

**Do you or your third-party partners collect data from this app?** No, we do not
collect data from this app. The label then reads **Data Not Collected**.

Why that holds, from the code and the privacy policy:

- The app makes no network connections of its own: no server, account, analytics,
  ads, tracking, third-party SDKs or iCloud.
- Health data is read and written on the device through HealthKit, and never leaves
  it. Apple's definition of "collect" is transmitting data off the device.
- The route map is Apple Maps (MapKit). iOS fetches map images of the area on screen
  from Apple, as for any app with a map; the app sends no workout data. That's
  Apple's system traffic, not collection by the developer.

## Age rating

Answer **None** or **No** to everything: parental controls, age assurance,
unrestricted web access, user-generated content, messaging, advertising, every
mature-theme, violence, sexuality and chance-based question, and both Medical or
Wellness questions.

On Medical or Wellness: "Health or Wellness Topics" means self-care or lifestyle
recommendations, such as calorie tracking or exercise advice. The app gives no advice;
it copies a workout and shows the copy's own duration, distance and energy. Expected
rating: **4+**. Answering yes would make it 9+; that's Joseph's call.

## Note for App Review

```
Workout Trim saves a trimmed copy of a workout in Apple Health, for when a workout kept recording after the user finished (for example, a bike ride that included the drive home).

The app writes to HealthKit only when the user taps "Save trimmed copy", and then writes exactly one new workout with its route, samples and pause/lap events from the chosen range. It never edits or deletes the original workout or any other data; HealthKit doesn't allow one app to change another app's workouts. The app has no account and makes no network connections of its own. The route map uses Apple Maps.

How to test:
1. On the test device, have a recorded workout with a route in Apple Health, for example an Outdoor Walk or Outdoor Cycle recorded on Apple Watch, or a workout added with any workout app that saves routes to Apple Health. Workouts without a route also work, but show sliders instead of the speed chart, and no map.
2. Open Workout Trim and allow Health access. Workouts from the last 60 days are listed.
3. Tap a workout. Drag the red lines on the speed chart to move the start or end, or use the Start and End steppers. The "Trimmed workout" section shows the new duration and distance.
4. Tap "Save trimmed copy". A new workout from Workout Trim appears in the list and in the Health app; the original is unchanged.
```

## Screenshots

What was uploaded to App Store Connect on 2026-11-30: five PNGs in
`data/out/app-store/screenshots-6.3/` (not in git), 1206 × 2622, no alpha, with the
same file names as the 6.9" set. App Store Connect required the 6.1"/6.3" iPhone
set and uses it for all iPhone sizes. They are resized from the 6.9" originals in
`data/out/app-store/screenshots/` (1320 × 2868, no alpha, from the iPhone 18 Pro Max
simulator), which is optional and was not uploaded. Apple's spec (fetched
2026-11-30) also accepts 1260 × 2736 or 1290 × 2796 for the 6.9" ("iPhone with
Dynamic Island, large display") set.

| File | Shows |
|---|---|
| `1-trim.png` | Trim screen: speed chart with the red lines at 5:00 and 60:00, and the map with the kept part in green |
| `2-route.png` | "Trimmed workout" totals (new duration 50m) and the Save button |
| `3-saved.png` | After saving: "Saved: 50m, 577 route points" |
| `4-list.png` | Workout list with the original (1h 25m) and the copy (50m) |
| `5-copy.png` | The copy reopened: 50m, 577 of 577 route points |

To redo them:

1. `xcrun simctl status_bar <UDID> override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 --dataNetwork wifi`
2. Build and run in a 6.9-inch simulator, allow Health access, tap **Add demo ride**,
   then drag the red lines to trim the ride to 5:00–60:00 and save.
3. Relaunch with `xcrun simctl launch <UDID> com.josephlin.WorkoutTrim -screenshots`,
   which hides the simulator-only **Add demo ride** button.
4. Capture each screen with `xcrun simctl io <UDID> screenshot data/work/<name>.png`,
   then strip alpha: `swift scripts/no-alpha.swift data/work/<name>.png data/out/app-store/screenshots/<name>.png`.
5. Resize each to the 6.3" size that was uploaded:
   `sips -z 2622 1206 data/out/app-store/screenshots/<name>.png --out data/out/app-store/screenshots-6.3/<name>.png`.

iPhone Duo screenshots (1398 × 2034 outer, 2007 × 2853 inner) become required in
April 2027 for apps built with the iOS 27.1 SDK or later; this build uses 27.2, so
updates after that date will need them.
