# Daily check-in

Check-in replaces Recall in navigation. Save sleep duration (0–24 hours, in
15-minute steps), one quality rating and one or more moods. Data lives at
`users/{uid}/checkIns/{local YYYY-MM-DD}`; saving again updates the same record.
Home displays today's saved answers and energy. Smart Plan reads the selected
day's record and shows an empty state if none exists.

Energy is a product heuristic: 45% sleep duration (capped at eight hours), 35%
quality, 20% mean mood score. Low is below 0.45; Medium below 0.75; otherwise High.
Mood scores: Calm .65, Energized 1, Foggy .2, Stressed .3, Tired .1, Motivated .8.
These weights are not a validated clinical or productivity model. All inputs and
model version 1 are stored; energy is derived consistently on read.

The focus chart uses a shared illustrative daily shape and scales its amplitude
with energy. Its highlighted late-morning peak is not a personalized prediction.
It does not reschedule tasks, use an AI service, import health data, or request
wake time or preferred focus period.

## Test manually

1. Restart the app. Open Check-in, select sleep quality and multiple moods, save.
2. Check Home's sleep/moods/energy and Schedule > Smart Plan's focus chart.
3. Select a day without a check-in: no prediction should be fabricated.
4. Edit today's answers and save; refresh to confirm persistence and chart changes.
5. Sign into another account: previous answers must not appear.
6. Try saving offline: keep answers and show a retry message. A timed-out write
   can finish when the network returns; retries use the same date document.

Run `flutter test` and `flutter analyze`. Firestore rules must be deployed before
the app can save check-ins.
