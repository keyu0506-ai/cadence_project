# Today’s plan

The first signed-in session each local day creates a plan once. The default
window is 9 AM to 9 PM, and automatic placement starts at the next quarter-hour
within that window. Schedule can extend the window through midnight. Tasks stay
whole, with at most five tasks and at least 30 minutes between blocks.

Selection prioritizes tasks due today, due tomorrow, overdue (oldest first), then
deadlines within seven days (soonest first). Check-in is optional. Its focus
curve can retime upcoming automatic blocks while preserving manual blocks.

Schedule shows the plan and **Tasks that need attention**. Users can fit
those tasks by adjusting their time, planned duration, or window, or send them
to the backlog. The backlog contains incomplete tasks outside the plan and
attention list. Today shows the same saved blocks as Schedule.

Firestore stores the plan in
`users/{uid}/todayPlans/{YYYY-MM-DD}`. Transactions prevent duplicate creation
and stale edits. Older plans keep their task order and gain the required break
spacing where the window allows it. Future saved plans remain viewable. The weekly generator is
outside this workflow.

## Legacy daily and weekly workflow

The following describes the legacy planner and saved plan format.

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

Work date is optional and stored on the task separately from its deadline.
Change it in Task details or from an unfinished Smart Plan task. Smart Plan
shows the task as a focus card on the selected date, even when that day
has no generated recommendations. View day opens the destination and Undo
restores the previous work date. Clear work date returns the task to automatic
planning. The Smart Plan date picker can open dates outside the current week.

Changing a work date leaves the freed slot open. The picker warns about
deadline and workload conflicts. Daily Refresh and weekly planning reserve
capacity for manually dated tasks before choosing recommendations. Manual
placements may exceed the suggested limits.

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

Plan rest of the week immediately rebuilds and atomically saves today–Sunday,
including manual plans; the button's helper text makes this explicit. No work-limit
or preview step is required. Today's check-in remains required, and Sunday plans
Sunday itself. Past dates stay disabled.

All incomplete tasks are considered, including overdue and later-week deadlines.
The existing deadline, energy/difficulty, duration, and stable-ID ranking is reused.
Overdue/due-today tasks take earliest capacity. Other tasks prefer on-time days
with the least scheduled work minutes (then task count, then date). If no on-time
slot exists, they remain eligible for a later day. Each task is assigned once.
This is a deterministic balancing heuristic; deadlines and urgency can make days
uneven. Daily order retains the ranking order.

Every plan starts at 9 AM, including today, and ends by 10 PM. Durations are not
shortened or split. Ten-minute breaks between tasks count against the 780-minute
window. Five tasks is a maximum. Missing durations retain the labeled 30-minute
default. Completed tasks are excluded. This generator replaces previous break
customizations with the same standard suggestions used by Refresh.

Tasks that cannot fit remain unscheduled in the normal calendar; their IDs, titles,
and reasons are saved in today's plan snapshot and displayed below the weekly
button, including after reopening. Deleted/completed tasks are filtered from this
list. No additional Firestore fields or rules are needed.
