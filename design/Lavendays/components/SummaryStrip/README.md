# SummaryStrip

A surface card that splits two or three quick stats with hairline dividers.

## Use
- Sits under the ScreenHeader. Each stat is an outlined 24px icon plus a short `body` phrase ("3 priorities", "2h free").
- Dividers use `border`; card uses `surface`, `radius-lg`, `shadow-card`.
- At most three stats; under large text, stack them in one column.

## The consumer provides
Icon and label for each stat. Tappable stats get a 48px target.
