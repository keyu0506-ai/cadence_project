# Manually refreshed daily plan

Smart Plan requires the selected day's check-in to generate today's plan. A
Generate plan button creates it; the refresh icon is the only way to rerank it.
Check-in and task streams never generate a plan automatically. Other dates in
the current week display their saved plan, or an empty state.

Ranking version 1 includes incomplete overdue tasks and tasks due through today
plus seven calendar days, inclusive. Earlier deadlines always win. For the same
deadline, High energy prefers difficult, medium, then easy tasks and longer
durations. Medium prefers medium, easy, then difficult and shorter durations.
Low prefers easy, medium, then difficult and shorter durations. Unknown durations
follow known durations within the same difficulty. Task ID breaks remaining ties.

`users/{uid}/dailyPlans/{YYYY-MM-DD}` stores ordered task IDs, generation time,
energy at generation, a canonical input snapshot, and ranking version. Comparing
the latest inputs with that snapshot drives “Updates available”; it does not
rerank. Task details remain live, deleted tasks disappear; completed tasks remain visible with an undo checkmark, and newly
added tasks wait for refresh. Existing IDs keep their place even if their due
date changes until refresh. Owner-only Firestore rules protect these records.

The focus chart still reflects the latest check-in. The list explicitly labels
the energy used when it was generated. This is a priority list, not time-block
scheduling or a claim that every task fits into today.

## Manual verification

1. Open Schedule > Smart Plan without today's check-in. Use Check in, save, and
   return. Select Generate plan.
2. Create overdue, due-today, and upcoming tasks; refresh. Check earlier deadlines
   come first. On equal deadlines, verify difficulty and duration ordering.
3. Change check-in from high to low energy. Confirm the order stays unchanged and
   Updates available appears. Tap refresh to apply the new ranking.
4. Add a task: it appears only after refresh. Delete or complete a saved task: it
   disappears without reordering the remaining tasks.
5. Restart the app: the saved order returns. Switch accounts: plans remain private.
6. Select a different day: it has its own saved plan. Only today can be generated.
7. A failed save shows a retry message. Like existing Firestore writes, a timed-out
   offline write may finish after reconnecting; retry writes the same daily record.


## Timeline version 2

Generate/Refresh selects at most five ranked tasks, one focus block per task.
The suggested start is the next quarter hour (capped at 23:59 near midnight),
and can be adjusted with Start at. Estimated durations are frozen when generated;
missing estimates use a labeled 30-minute default. Later times crossing midnight
include a day offset. These are suggested times, without availability checking.

Ten-minute suggested breaks separate tasks. Tap a break to enter 0–120 minutes;
zero skips it while keeping an editable placeholder. Changing a break or start
updates subsequent timestamps without reranking. Refresh retains start time and
resets breaks. Completion persists to the task and leaves its card in place for
undo; refresh excludes completed tasks. Historical plans are read-only.

Existing version 1 plans display only their first five IDs until refreshed.
Refresh upgrades their saved timing. Firestore version 2 stores startMinutes,
durations, defaultDurations, and breaks alongside the existing ranking snapshot.

Test: generate, change a break, restart, then confirm timing persists. Mark done
and undo. Change check-in and verify only Refresh changes the order. Refresh
must retain start time and reset break suggestions.


## Manual task edits and ordering

Tap a focus card to edit title, subject, notes, deadline, difficulty, estimated
working duration, and the block start (24-hour HH:mm). Task details and daily
plan timing save in a single Firestore batch. A task cannot start before the
preceding task and break; later blocks shift forward to avoid overlap. Task
start overrides and duration snapshots belong to the selected daily plan.

Drag the handle onto another task to move that task to its position. Completed
tasks may also be moved. Break durations stay in their original positional slots;
they do not move with tasks. Dragging clears individual start overrides and
recalculates the timeline from the plan start. Changes persist across restarts.
Refresh asks before replacing an edited/reordered plan. Cancel preserves it.

Verification covers editor validation, persisted timing, drag order, retained
break positions, completion, and cancellation of the refresh confirmation.


## Rest-of-week planning

From today in Smart Plan, choose Plan rest of week, enter a daily work limit in
minutes, and preview before saving. Saving replaces tomorrow–Sunday plans in one
Firestore batch, with explicit confirmation that manual future plans are replaced.
Today is never written, and its reserved task IDs are excluded. Sunday offers no
remaining-week action. Past dates in the Smart Plan selector are disabled.

The planner uses today's saved energy and deadline ranking. It assigns incomplete
tasks due by Sunday at most once, no later than their due date, up to five per day.
Work limits exclude breaks; timelines begin at 9 AM and also fit before midnight.
Missing durations use 30 minutes. Overdue/due-today tasks not reserved today and
items that cannot fit are listed as unassigned, remaining in the normal calendar.
No deadlines are changed. The limit and source check-in date persist in the plan
input snapshot; future plans are labeled provisional. Future plans remain viewable;
when their date arrives, check in and manually refresh to personalize that day.
