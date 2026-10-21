# Daily check-in

Check-in replaces Recall in navigation. Save sleep duration (0–24 hours, in
15-minute steps), wake-up time, one quality rating and one or more moods. Data lives at
`users/{uid}/checkIns/{local YYYY-MM-DD}`; saving again updates the same record.
Home displays today's saved answers and energy. Smart Plan reads the selected
day's record and shows an empty state if none exists.

Energy is a product heuristic: 45% sleep duration (capped at eight hours), 35%
quality, 20% mean mood score. Low is below 0.45; Medium below 0.75; otherwise High.
Mood scores: Calm .65, Energized 1, Foggy .2, Stressed .3, Tired .1, Motivated .8.
These weights are not a validated clinical or productivity model. All inputs and
model version 2 are stored; energy is derived consistently on read.

The version 2 focus chart covers 16 hours from the entered wake-up time. Its
rule-based main peak is three hours after waking, with a smaller secondary rise
10 hours after waking. Recommended window length is 60/90/120 minutes for
Low/Medium/High energy, centered on that main peak. Energy also scales the curve.
These timing rules are product assumptions, not measured concentration.

The shaded band marks the recommendation. A separate line and dot mark Now,
refreshed every 30 seconds, only on today's chart and within its displayed range.
Clock labels crossing midnight include +1 day. Legacy records still load; without
wake-up time they show a prompt instead of an invented focus window. Update today's
check-in to add it. No AI service, task reordering, or focus preference is involved.

## Test manually

1. Restart the app. Open Check-in, select wake-up time, sleep quality and multiple moods, save.
2. Check Home's sleep/moods/energy and Schedule > Smart Plan's focus chart.
3. Select a day without a check-in: no prediction should be fabricated.
4. Edit today's answers and save; refresh to confirm persistence and chart changes.
5. Sign into another account: previous answers must not appear.
6. Try saving offline: keep answers and show a retry message. A timed-out write
   can finish when the network returns; retries use the same date document.

Run `flutter test` and `flutter analyze`. Firestore rules must be deployed before
the app can save check-ins.
