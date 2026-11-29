# Glance keyboard integration

Approved design: rename Capture to Bulk Add Issues. In the Glance main view,
I (including Shift-I) opens Create Issue, B opens Bulk Add Issues, S opens Quick
Session, and left/right arrows change days. Existing global Glance and Escape
shortcuts stay intact. Ignore action keys while editing or showing a dialog,
with Command/Control/Option modifiers, or on key repeat. Respect Today, Away,
and active-session restrictions.

Implementation plan:
- Add focused keyboard tests for action routing, modifiers, editing, dialogs,
  and active-session/day restrictions; confirm they fail before implementation.
- Add a small keyboard action router using the existing panel event monitor.
- Update visible naming and show shortcut hints in the header/menu.
- Run unit tests and patch hygiene checks; rebuild the Debug app.
