## Design system: Lavendays
- All new and migrated UI uses the Lavendays system: design/Lavendays/README.md and
  lib/core/design_system/lavendays.dart. Read both before any UI change.
- Colours, spacing, radii, shadows and text styles come only from Lavendays
  tokens. No Color(0x…), Colors.* (except transparent), fontFamily strings,
  or raw numbers for radius or padding in feature code. Missing a value?
  Add a token and say so.
- Build screens from lib/core/widgets/ components. Don't restyle a
  component inside a feature; change the shared component instead.
- Fraunces for titles, tasks and dates; Instrument Sans for everything else.
- One primary button and one selection-filled card per screen.

The guard in test/design_system_test.dart scans lib/features/ for banned
styling expressions. Remove matching entries from the legacy baseline as
screens migrate. Keep checks for primary actions and highlighted cards in UI review.
