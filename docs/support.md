# Workout Trim support

Workout Trim saves a trimmed copy of an Apple Health workout, for when a workout kept
recording after you finished.

## Getting help

Open an issue at <https://github.com/JosephLin/workout-trim/issues>. Say which iPhone
and iOS version you have and what happened. Issues are public, so please don't include
personal or health details.

The app is free and open source ([MIT license](https://github.com/JosephLin/workout-trim/blob/main/LICENSE)),
and provided as-is. It's a small personal project, so issues may not get an answer.

## FAQ

### Why does it save a copy instead of editing my workout?

HealthKit doesn't let one app edit or delete a workout another app saved, such as one
from Apple Watch. So Workout Trim saves a new workout covering the start and end you
choose. The original stays as it was until you delete it.

### How do I delete the original?

In the Health app, go to **Browse → Activity → Workouts → Show All Data**, swipe left
on the original workout and tap **Delete**. To tell the two apart, tap a workout: the
copy lists Workout Trim as its source. The copy has its own route and samples, so
deleting the original doesn't change it.

### Are pauses and laps kept?

Yes. Pauses and laps inside the range you keep are copied to the new workout, so its
duration counts the time you were moving, as the original's did.

### What does the copy include?

The route, and distance, active and resting energy, heart rate, cycling power, cadence
and speed samples, all from the range you keep. Other kinds of data the original has
aren't copied.

### Why don't I see an older workout?

The app lists workouts from the last 60 days, up to 100 of them.

### Does the app send my data anywhere?

No. See the [privacy policy](privacy.md).
