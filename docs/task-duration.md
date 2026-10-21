# Estimated task duration

`estimatedMinutes` is an optional integer on drafts and saved tasks. AI suggests
total active work time from scope and difficulty, excluding breaks; vague tasks
return null. Existing tasks without the field load with no estimate.

The capture review card shows the estimate. Tap it or Edit task to change or clear
the minutes. Calendar editing supports the same field; Home task details display
minutes/hours. Only the reviewed value is saved, and changing other fields keeps it.

Validation permits blank or 1–10080 whole minutes (up to 168 hours of active work).
Duration is not a deadline or a scheduled time slot. Deadline-calendar tasks can
have no duration estimate; future automatic time-slot scheduling should require
a positive duration. This change does not add scheduling or task reordering.

Test: extract a task, edit its estimate to 90, save, refresh, and verify 1 hr 30 min
in Home details. Edit it in Calendar, then clear the duration and save. Try 0,
negative and fractional values; these should be rejected. Old tasks still load.
