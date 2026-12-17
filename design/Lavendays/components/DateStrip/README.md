# DateStrip

A week strip for picking a day: weekday over day number, the selected day ringed in `action`.

## Use
- Weekday in `date-day`, number in `date-num`, both Fraunces.
- Selected day: `selection` fill, 1.5px `action` ring, `radius-xl`, text in `action`.
- Each day is at least 48px wide; the strip scrolls sideways for more than a week.

## The consumer provides
The dates, the selected date and a change callback. Each day is a button labelled with the full date.
