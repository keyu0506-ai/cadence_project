# TaskRow

A single task in its own card with a checkbox, title and time.

## Use
- Checkbox is 26px with `radius-sm` and a 1.5px `outline` edge; checked fills with `action` and a `on-action` tick. The whole row is the tap target.
- Done tasks: title struck through in `secondary`, time in `secondary`.
- Gap between checkbox and title `space-4`.

## The consumer provides
Title, optional time, checked state and the toggle callback. Announce it as a checkbox with the title as its label.
