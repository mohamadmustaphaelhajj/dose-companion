# Benchmarks

Targets are spec Section 17. Measurements on both parents' phones go in the table below.

## How to measure on a phone

1. Open the app fresh (swipe it away first) so the start time is a cold start.
2. On Today, **press and hold the "Today" title**. The Phone check opens.
3. Tap **Test the camera (10 seconds)** and point the back camera at any printed label.
4. Tap **Test saving**.
5. For bottle-check timing, run a few "Check the bottle" checks first; each live check that finds a result is timed.
6. Tap **Copy results** and paste them here (or into the project chat).

Nothing is saved or sent by the phone check; the numbers stay in memory until the app closes.

## What is measured

| Row | How | Spec 17 target |
|---|---|---|
| App start to first screen | `main()` to the first frame of Today or the family list. Excludes the engine's own startup before `main()`, so the real figure is a little higher. | ≤ 2.0 s (p50) |
| Camera start | Asking for the camera to the image stream running (phone check or live bottle check). | ≤ 1.0 s (p50) |
| Camera frames | Frames delivered by the camera stream over 10 s. | ≥ 15 per second |
| Label reads | ML Kit text reads over 10 s (one at a time; frames that arrive meanwhile are skipped) and the average time per read. Two agreeing reads decide a bottle check. | ≥ 1 per second (proxy for a 2 s match) |
| Bottle checks this run | Live bottle check: camera open to an agreed reading, median. | ≤ 2 s (p50) |
| Saving on the phone | Median of 20 small writes to the app's database (a settings row, not the dose journal). | ≤ 100 ms |

Not measured yet: notification tap to camera preview, setup scan first draft, battery per session, and anything for the hand-to-mouth detector (not built).

## Results

| Date | Phone | Start | Camera start | Frames/s | Reads/s (each) | Bottle check | Saving | Notes |
|---|---|---|---|---|---|---|---|---|
| | | | | | | | | No phone results yet |
