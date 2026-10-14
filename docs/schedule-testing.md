# Schedule

Calendar uses saved task deadlines; Smart Plan currently displays deadlines for
the selected day, not optimized sessions. It defaults to today and permits only
the current Monday–Sunday week. The week refreshes each minute and on app resume.

## Manual checks

1. Sign in, open Schedule, and tap an empty date. Enter a title and save.
   The deadline should default to that date. Verify the task on Home and refresh.
2. Tap the same date and choose Add task. Add four tasks total; the date should
   show three previews and “+1 more”. Open the date to see all four.
3. Open a task, edit its subject, notes, difficulty and deadline, and save.
   Verify the task moves to the new deadline and Home updates.
4. Delete a task: Cancel should retain it; confirming should remove it from
   Calendar and Home. A different signed-in user must never see these tasks.
5. Browse previous/next months and use Today. Check narrow screens and long titles.
6. Switch to Smart Plan. Today should be selected, all seven current-week dates
   available, and no week navigation offered. No generated work times are shown.
7. Disconnect before saving. Errors should preserve the form; retry uses the same
   task ID. A timed-out Firestore write may still finish after reconnection.

Task deletion requires the updated owner-only delete rule in `firestore.rules`.
Run `flutter test` and `flutter analyze` for automated checks.
