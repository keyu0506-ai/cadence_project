# StatusChip

A pill that states a task or plan status with an icon, a tint and a word.

## Use
- Three tones: success (`success-surface` + `success-ink` icon), warning (`warning-surface` + `warning-ink`), error (`error-surface` + `error-ink`). Label text stays `ink`.
- Always icon plus word, so the status never depends on colour alone.
- `radius-pill`, at least 40px tall, label in `label`.

## The consumer provides
Tone and label. Not interactive unless it opens details; then make it a button.
