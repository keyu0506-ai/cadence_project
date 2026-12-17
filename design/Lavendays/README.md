# Lavendays

Lavendays is the design system for a calm day planner: a soft lavender canvas, warm paper cards, one deep plum for actions, and Fraunces headings over Instrument Sans text. It was built from the Lavendays reference sheet (see Assets → Reference), with the fonts already bundled in the Cadence app. The design system board (Assets → Reference → `lavendays-board.png`) shows the whole system on one page: use it as the visual target.

## Principles

- **Calm first.** One highlighted card per screen (Up next), one primary button per screen. Everything else is paper on lavender.
- **Serif for what you plan, sans for what you read.** Titles, tasks and dates are Fraunces; stats, times, labels and buttons are Instrument Sans.
- **Soft, not flat.** Rounded cards (`radius-lg`) with a faint lilac shadow (`shadow-card`). No hard grey shadows, no gradients, no coloured side stripes.
- **Say it plainly.** Short sentence-case labels and numbers people can act on.

## Voice and content

| Do | Don't |
| --- | --- |
| "3 priorities", "2h free" | "You have 3 high-priority items" |
| "Move planning to 1:00 PM?" | "Would you like us to reschedule?" |
| "Review plan" (verb first) | "OK", "Submit" |
| "Add a name for this task." | "Invalid input" |

- Sentence case everywhere, including buttons and headings ("Date selection").
- Times: 24-hour style in lists ("11:30"), 12-hour with AM/PM in sentences ("1:00 PM"). Pick one per app and stay with it.
- Dates in full in headers: "Wednesday, December 2". Short weekday in the date strip: "Wed".

## Colour

| Token | Hex | Use |
| --- | --- | --- |
| `canvas` | #F4EFFB | Screen background |
| `surface` | #FFFDF9 | Cards, lists, nav, fields |
| `selection` | #E9DDF8 | Up next card, selected nav item, selected chips |
| `ink` | #241D32 | Main text |
| `secondary` | #554B64 | Supporting text, inactive icons |
| `action` | #563B66 | Primary buttons, selection rings, links |
| `border` | #D9CEEB | Hairline dividers (decorative only) |
| `outline` | #8C78AE | Field and checkbox edges, focus rings |

Rules:
- Text is `ink` or `secondary` on `canvas`, `surface` or `selection`; all pass 4.5:1. Text on `action` is `on-action`.
- `border` is too light to be a control's only edge (1.5:1). Inputs and checkboxes use `outline` (3.8:1). This token is an addition to the reference, which shows a lighter field edge.
- Status colours (success, warning, error) come in surface/ink pairs and always appear with an icon and a word.
- `accent` (lavender) is for illustration only, never text.

## Typography

- **Fraunces** (variable, 100–900) for `display`, `headline`, `section`, `feature`, `item` and the date strip.
- **Instrument Sans** (400/500/600/700) for `prompt`, `body`, `body-strong`, `time`, `button`, `label` and `caption`.
- Times use tabular figures so they line up in a column.
- The reference shows "Deep work" in italic. The app bundles no Fraunces italic yet, so `feature` is upright. Add `Fraunces-Italic` to match it.
- Both fonts are bundled files (SIL Open Font License), so iOS and Android render the same. Don't rely on Georgia or SF Pro: Android has neither.

## Layout

- Screen gutters `space-5` (20px); `space-4` on very narrow phones.
- Cards stack `space-3` apart; sections `space-6` apart; `space-8` under the screen title.
- Card padding `space-4` vertical × `space-5` horizontal. List rows at least 56px; every tap target at least 48px.
- Radii: `radius-md` for buttons and fields, `radius-lg` for cards and the nav pill, `radius-xl` for sheets and the selected day, `radius-pill` for chips.
- Spacing and radii were read from the reference at phone scale, so treat them as a starting point.

## Iconography

Outlined icons with a 1.75px stroke and round caps and joins, drawn on a 24px grid: timer, calendar, home, check-square, warning triangle, x-circle. They're `ink` by default, `action` when active, and the status ink inside chips. In Flutter, use an outlined, rounded icon set such as Material Symbols Rounded (weight 300) or Lucide, and stay with that one set. Don't use filled icons or emoji in the UI chrome.

## App icon

A cream clock face on a dusty lavender tile (`clockTile`, `#8268A2`), with a lavender sprig as the minute hand. The shared artwork in `assets/brand/lavendays-clock.svg` is the source for the in-app logo, favicon, and launcher icons.

## Components

Today is built from these, top to bottom: **ScreenHeader** → **SummaryStrip** → **UpNextCard** → **AgendaList** → **SuggestionCard** → **BottomNav**. Other screens reuse **DateStrip**, **TaskRow**, **TextField**, **StatusChip** and **Button**. Each component page lists the tokens it uses and what the screen must supply.

## Using this in Flutter

1. Bundle the fonts under `assets/fonts/` and declare them in `pubspec.yaml`.
2. Put every colour, spacing step, radius and text style from `tokens.json` in one theme file. Map it into `ThemeData` (`colorScheme`, `textTheme`) plus a small tokens class for the rest.
3. Build each component once in a shared widgets folder, then compose screens from them.
4. In feature code, use no raw hex colours, numbers for radii or font names: add a token instead.

## Not covered yet

Dark theme, motion, bottom sheets, dialogs, empty and loading states, and the Calendar and Tasks screens. The reference doesn't show them. Add them here as they're designed.
