# AgendaList

A surface card listing the rest of the day: Fraunces titles on the left, times on the right, hairline rules between.

## Use
- Rows are at least 56px tall; title in `item`, time in `time` with tabular figures.
- Dividers are 1px `border`, inset by the card padding (`space-5`); no divider above the first row.
- Long titles wrap to two lines; the time stays top-aligned with the first line.

## The consumer provides
The rows (title, time). Empty day: a single `body` line in `secondary`, e.g. "Nothing else today".
