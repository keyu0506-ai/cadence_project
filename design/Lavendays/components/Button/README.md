# Button

Buttons in three weights: primary (one per screen), secondary and text.

## Use
- Primary: `action` fill, `on-action` label, `radius-md`, 48px tall; full width inside cards.
- Secondary: `surface` with a 1.5px `outline` edge and `action` label. Text: `action` label only.
- Labels in `button`, sentence case, a verb first ("Review plan").
- Disabled: `selection` fill with `secondary` label. Focus ring: 2px `outline`.

## The consumer provides
Label, variant and the press callback; keep the label while loading.
