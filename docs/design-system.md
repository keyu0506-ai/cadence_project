# Lavendays design system

[The Lavendays specification](../design/Lavendays/README.md),
[design tokens](../design/Lavendays/tokens.json), and
[reference board](../design/Lavendays/assets/Reference/lavendays-board.png)
define new UI. The [Flutter implementation](../lib/core/design_system/lavendays.dart)
uses lowerCamelCase for token names that contain hyphens, such as `space5` for
`space-5`. Fraunces and Instrument Sans are bundled with the app.

Open `/design-system` in the running app to see the
[widget gallery](../lib/core/design_system/lavendays_gallery.dart). The first
section assembles the Today reference. The rest demonstrates date selection,
task completion, field validation, statuses, and button variants. Gallery
controls use sample data and keep changes local to the gallery.

Use the [shared widgets](../lib/core/widgets/lavendays_widgets.dart) when
migrating a feature. Keep the existing workflow and check compact widths,
larger text, and relevant states. Schedule suggestions must let users review
the proposed change before they confirm it. Add new shared roles or components
to the design system in the same change.

The current feature screens still reference the older theme helpers where
they have yet to migrate. The app root supplies the new Material theme to all
routes.
