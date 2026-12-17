# TextField

An outlined field with the label sitting in the top edge.

## Use
- Box: `surface`, `radius-md`, 1.5px `outline` edge, at least 52px tall. Label in `label` and `action`.
- Focus: 2px `action` edge. Error: 2px `error-ink` edge, label and a short help line in `error-ink`.
- Error text says what to do ("Add a name for this task."), not what went wrong.

## The consumer provides
Label, value, change callback and an optional error message. Keep the label visible when filled.
