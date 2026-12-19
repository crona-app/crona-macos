# Changelog

All notable changes to **Crona for macOS** are documented here.

## Unreleased

## [1.1.0-beta.10] - 2026-12-19

### Fixed

- Handle empty Bulk Add Issues parse results without an invalid-response error, clear stale errors when input is emptied, and explain the `- ` issue-line format when no issues are recognized.

## [1.1.0-beta.9] - 2026-12-02

### Added

- Add Glance keyboard actions: I creates an issue, B opens Bulk Add Issues, S opens Quick Session, and arrow keys change days. Editing fields and open dialogs keep their own keyboard input.
- Show wellbeing gauges for Mood, Energy, Sleep, and Screen time remaining. Before a check-in, show seven-day averages; afterward, show daily values with averages for comparison.
- Show an Away icon and label in the menu bar instead of the selected idle text.
- Add shared calendar heatmap and metric settings for Stats, Glance, and the TUI. Choose Day Alignment or worked time, excluding breaks.

### Changed

- Migrate Stats, Glance, calendars, Review and menu-bar score to Day Alignment, with separate Alignment/Plan/Rhythm gauges and explicit unavailable-versus-zero states.
- Use daemon `day_alignment_v2` results directly, including unioned overlap, equally weighted period results and current-settings historical interpretation. Require protocol `2.0`; older daemons must be updated.
- Keep activity metrics independent and leave Review chart gaps for unassessed days.
- Add the Crona logo to Glance, keep its actions in one row, center the day switcher, and hide day navigation during active sessions.
- Combine issue actions in an Add Issue menu and rename Capture to Bulk Add Issues.
- Use a continuous worked-time heatmap: progressive green through eight hours, yellow at sixteen, and red at twenty-four, with stronger short-day contrast.

### Fixed

- Reconcile settings before refreshing alignment and reject stale responses after settings, timezone or date changes.
- Reload alignment when reopening Review, preserve successful results when retrying another endpoint, and keep visible calendar dates cached.
- Stop calendar loading indicators on failures and offer retries. Keep future and padding cells free of score indicators.
- Reject malformed reporting timestamps and suppress scores for unknown statuses.
- Show Away calendar dates with a walking icon, Away label, and a distinct green background, without scores, worked time, or activity shading, even when cached data exists.

## [1.1.0-beta.8] - 2026-11-26

### Added

- Add an optional Wellbeing pane with the selected day's check-in status and an on-demand check-in form.
- Add Away Mode to Glance. Mark today as away or turn off manual Away Mode from Glance. The Away screen replaces Issues and Habits on rest days and recorded away days.

### Changed

- Reorganize Glance into an overview and a work area with adaptive rows, a single-column option, and a live Settings preview. The overview keeps the Day Summary gauges visible and opens Calendar in week view with an expandable month.
- Open issue and habit details in an on-demand Selection popover beside the pointer. Keyboard selection anchors the popover to the selected row.
- Redesign Away settings with weekday buttons and a calendar for scheduling one-off dates. The scheduled list shows today and future dates and preserves past entries in storage.

### Fixed

- Show the updated break countdown in the cursor notice, HUD, menu bar, Now popover, and Glance after a break is deferred.
- Keep Glance and Break Screen visible across macOS Spaces, including eligible full-screen Spaces.
- Play requested timer boundary and pre-break warning sounds. If local playback fails, allow the daemon to try its fallback.

## [1.1.0-beta.7] - 2026-11-19

### Added

- Add Settings > Glance and a centered customization panel with widget visibility, ordering within columns, a proportional layout preview, starting issue section, unfinished-habit filtering, opening-date preferences, and Restore defaults.
- Add a dedicated timer HUD expansion action showing issue context and description above the running timer, session controls, and timed-session progress. Collapse on blur, Escape, or the collapse button without interfering with hover actions or dragging.
- Add a Shortcuts setting for screen-centered or menu-bar-anchored hotkey popups. Centered popups follow the pointer’s display and remain centered as content resizes; menu-bar clicks retain their usual placement.

### Changed

- Show the shared timer and progress in Glance during active sessions, replacing task lists and Selection. Retain enabled Calendar and Summary cards when space permits, match the timer card’s height to the supporting column, and center its content.
- Block task editing, creation, capture, and new-session setup in Glance while a session is active. When Selection is hidden outside a session, open details centered over Glance using its selected day and lists.
- Improve Shortcuts settings grouping, text size, and spacing.
- Reduce idle UI retention by creating the menu popup on demand, releasing Library content on close, and suspending Glance background refreshes and discarding its caches while closed.
- Batch stats refresh events, bound calendar snapshots to three recently used months plus active dates, and use cached or stream-scoped issue data for HUD descriptions.
- Limit the local build-and-run script to stopping Debug build executables, leaving installed and Release instances untouched.

### Fixed

- Transition directly from the expanded timer HUD into the completion form without an intermediate collapse.

## [1.1.0-beta.6] - 2026-11-19

### Changed

- Keep Glance open after actions and host task editors and confirmations centered over its overview, reusing existing drafts.
- Fit menu popup windows and Glance dialogs to their content; animate native popup height around a stable top edge and share one outer glass background.
- Keep Glance beneath blocking timer prompts and use its selected date for habit actions.

### Fixed

- Remove the invisible area below short popup windows from window captures.
- Reserve dedicated footer space in habit details so history text cannot overlap action buttons.
- Keep Glance visible during app deactivation and reconcile unexpectedly hidden windows so the menu popup is not blocked.

## [1.1.0-beta.5] - 2026-11-18

The fifth 1.1.0 beta adds Glance, a fullscreen overlay for your day, and configurable global shortcuts, and simplifies timer setup and time entry.

### Added

- Add Glance, a fullscreen overlay with responsive native glass widgets, inline focus setup and issue capture, habits, and today’s progress. Open it from the Crona menu or assign Toggle Glance in Shortcuts.

- Add Settings > Shortcuts with configurable global shortcuts for Show Crona, Create Issue, Start Focus Session, Pause / Resume Session, End Session, and Open Settings. Existing Settings bindings are preserved; new actions start unassigned. Interface shortcuts also work with the menu bar icon hidden.

### Changed

- Use Quick Session consistently for sessions started without an issue, including timer setup, active timers, and completion actions.
- Replace expanding focus timer setup cards with directly editable duration and cycle fields, compact presets, stable break rows, and a fixed-position start action.
- Replace check-in and manual-session duration dropdowns with hour/minute text inputs, preserve individual minutes when editing check-ins, and allow direct entry of sleep scores from 0 to 100.
- Use hour/minute duration notation consistently for popup targets, estimates, timer presets, and pre-filled edit fields; custom timer durations accept the same notation and habit logs retain second-level precision when needed.
- Remove the extra background band behind the issue and habit details action footer.

### Fixed

- Ignore late habit refreshes for a previously selected day and clear the list when the day changes.
- Replace the pointer countdown with a brief Break deferred confirmation after a confirmed deferral, then dismiss the stale boundary warning.
- Treat omitted daily-plan entries as an empty plan and show the normal planned-issues empty state instead of a decoding error.

## [1.1.0-beta.4] - 2026-11-15

The fourth 1.1.0 beta adds a Library window for check-in history and Review, compacts the daily summary, and keeps item actions available while browsing longer details.

### Added

- Add a resizable Crona Library window with searchable check-in history, fixed-date editing, confirmed deletion, and week/month Review.
- Review work and wellbeing trends, plan outcomes, estimate accuracy, previous-period completion, and recorded away days using existing daemon data.
- Inspect Review charts with nearby hover tooltips, a date guide, and highlighted points; readouts disappear when the pointer leaves the graph.
- Show habit progress, 7- and 30-day hit-rate rings, a 14-day outcome strip, and recent entries in habit details.
- Show a time-used ring, worked time, and remaining or overrun estimates in issue details.
- Keep issue and habit actions in a fixed footer, including the habit duration editor, so long details never push primary actions offscreen.
- Show a shared recovery panel for recorded historical away dates across Issues, Habits, Wellbeing, and Stats, retaining day/calendar and Library navigation while hiding daily content and creation actions.
- Consolidate daily Stats into Score, Worked, Issues, and Habits gauges, with focus percentage beside the score and a shared sessions, average, and breaks row.
- Browse filtered issue and habit details with previous/next controls and arrow keys, retaining the source list on return.
- Show the selected day's seven latest issue updates as an always-visible activity timeline in Stats, with event icons, readable status changes, and links to available issues.
- Display check-in creation and update times in Wellbeing and Library, using daemon timezone and date preferences.
- Add a local build-and-run script and Codex Run action.


### Fixed

- Recover cleanly after daemon disconnects and ignore connection work from an earlier connection attempt.
- Clear stale issue lists on date changes and ignore late responses for previously selected days.
- Preserve newer tag-filter changes when saves overlap or a settings refresh arrives during a save.

## [1.1.0-beta.3] - 2026-11-06

The third 1.1.0 beta moves updates to crona.work after the project's move to the `crona-app` GitHub organization, calms the focus-complete popups, and keeps the Issues tab on the daemon's day.

### Added

- Add a Completion Celebration setting (None, Glow, Confetti) that plays a green screen-edge glow or two confetti cannons on the active screen when a focus block completes. Reduce Motion turns it off.

### Changed

- Read updates from `https://crona.work/updates/mac/appcast.xml`, which follows the feed wherever it is hosted.
- Point docs, GitHub, Support, and Feedback & Roadmap links at the `crona-app` organization, and send feedback to GitHub Discussions instead of UserJot.
- Make an available update easier to notice: the menu bar icon shows an up-arrow and a larger dot, the dot also appears during sessions, and the popup shows a pinned **Crona X available** pill at the bottom.
- Rework the focus-complete, Add more time, and End Session popups: a completion ring, one focused-time line, a session count for today, extension chips, and one issue card with repo, stream, and time against the estimate.

### Fixed

- Keep the Issues tab on the daemon's logical day after a day change or a reconnect, instead of showing yesterday until the app restarts.

## [1.1.0-beta.2] - 2026-10-27

The second 1.1.0 beta adds the delay penalty, carry-over, tags, and bulk issue capture with an Inbox, and organizes the Issues tab around a shared day.

### Added

- Share one selected day across the Issues, Habits, Wellbeing, and Stats tabs; future days are blocked.
- Split the Issues tab into Planned, Overdue, and Upcoming sections like the TUI, with pinned issues first.
- Show a High risk marker for delay-penalized issues in the Issues tab, issue details, and Stats.
- Show Carried ×N and Stalled badges, carry an issue to tomorrow with Undo, and show carry and stall history in issue details. Past days keep issues they carried away.
- Add a capture sheet that imports several `- ` lines at once with a live preview, and autocompletes `#` targets, `~` estimates, `@` dates, and `+` tags.
- Show the system Inbox as a fourth Issues section with Move to, and hide it from repo and stream pickers.
- Show tags as color dots on issue and habit rows and in details, filter the Issues and Habits tabs by tag in sync with the TUI, tag items in the creators and with Edit Tags, and show focus time by tag in Stats.
- Explain carry, stall, risk, and tag markers in delayed hover popovers.

### Changed

- Require daemon protocol `1.7` for the new core planning, tag, and capture contracts.
- Pin the day pill and section switch, scroll only the issue list, and move Start Ad Hoc below it.
- Drop the repeated status icon beside issue titles.

### Fixed

- Fail daemon requests whose response is cut off instead of hanging, and guard the socket against SIGPIPE.
- Skip malformed alert deliveries instead of stopping the alert stream.

## [1.1.0-beta.1] - 2026-10-10

The first 1.1.0 beta adds ad hoc focus sessions, updates core compatibility, and refines the menu-bar popup and floating timer.

### Added

- Start ad hoc Stopwatch, Pomodoro, or Timer sessions without selecting an issue.
- Finish ad hoc sessions by attaching to an eligible issue, creating an issue, or keeping the session as ad hoc, with a required session summary.
- Use the same attribution workflow from the menu-bar popup, floating timer, and timer alert popups.
- Enable a subtle neutral progress background for Pomodoro and Timer sessions in the floating timer settings. The fill updates smoothly at 50 ms intervals, follows the current segment, and has a Settings preview.

### Changed

- Require daemon protocol `1.6` for compatibility with the new core timer and session contracts.
- Replace layered popup scrims and background controls with direct form presentation.
- Align issue and habit forms, destination pickers, and primary actions; clarify required fields and improve initial focus and overflow scrolling.
- Improve Stats hierarchy with bordered metric and outcome sections, clearer date navigation, and readable supporting labels.
- Improve Wellbeing labels, keyboard access, selected-state announcements, and reduced-motion behavior.
- Continue gating other tabs while a focus session is active or today is Away.

### Fixed

- Preserve unscheduled issues when saving unrelated edits and allow issues to have no scheduled date.
- Default new issue scheduling to the daemon's logical day.
- Prevent duplicate issue submissions while creation, refresh, and follow-up actions complete.
- Disable Create & Focus while a session is already active.
- Retain created issues when retrying ad hoc completion so retries do not create duplicates.
- Refresh daily totals and Stats when another client edits or deletes session history.
- Focus the session summary field when completion is submitted without a summary.

### Compatibility

- Apple marketing version: `1.1.0`.
- Build number: `19`.
- Semantic release version: `1.1.0-beta.1`; beta release channel.
- Required daemon protocol: `1.6`. Daemons reporting `1.5` are incompatible.

## [1.0.0] - 2026-09-13

First stable release of Crona for macOS: a native, daemon-backed menu-bar client for focus sessions, issues, habits, wellbeing, Stats, Away Mode, and configurable timer workflows.

- Added issue and habit creation, editing, planning, scheduling, completion, and deletion workflows.
- Added wellbeing check-ins, manual session logging, historical Stats calendars, Away Mode, and configurable date presentation.
- Added authoritative daemon-backed Pomodoro behavior, break deferral, hard-limit decisions, notifications, and protocol compatibility handling.
- Added configurable floating timer HUD, native Settings, global Settings shortcut, menu-bar/Dock controls, accessibility refinements, and stable popup presentation.
- Added signed Sparkle updates, universal packaging, notarized DMG/ZIP distribution, CI validation, release documentation, and daemon recovery tooling.

### Compatibility

- Apple marketing version: `1.0.0`.
- Build number: `18`.
- Required daemon protocol: `1.5`.
- The matching daemon must support habit mutations, `dashboard.focus_score_range`, session/issue mutations, and daemon-owned break-deferral behavior.

## [1.0.0-beta.16] - 2026-09-03

Crona for macOS v1.0.0-beta.16 fixes stale issue status actions after using the menu-bar companion.

### Fixed

- Issue-card status menus now refresh when a focus session starts or ends, so they no longer incorrectly report that status cannot be changed while a session is active.

### Compatibility

- The Apple marketing version remains `1.0.0`; the build number is `17`.
- The daemon must report protocol version `1.5` during handshake.

## [1.0.0-beta.15] - 2026-08-20

Crona for macOS v1.0.0-beta.15 improves hard-limit decision making and strengthens release validation.

### Added

- Contextual session-time summaries on hard-limit decision, extension, and commit screens.
- Main-branch and pull-request CI for the macOS unit test suite.

### Changed

- Hard-limit actions now distinguish between deciding whether to continue, choosing an extension, and committing completed work while showing the same authoritative spent and limit values.
- Popup sizing keeps the new context visible without introducing scrolling.
- Custom semantic status colors and transient popup surfaces continue to adapt to the surface underneath them.

### Fixed

- Committing a paused or running stopwatch session now decodes the daemon's timer-state response correctly instead of reporting a missing `ok` field.

### Compatibility

- The Apple marketing version remains `1.0.0`; the build number is `16`.
- The daemon must report protocol version `1.5` during handshake.

## [1.0.0-beta.14] - 2026-08-18

Crona for macOS v1.0.0-beta.14 expands habit management in the menu-bar companion and updates the daemon protocol contract.

### Added

- Habit creation, editing, and explicit deletion confirmation from the menu-bar popover.
- Habit detail, kebab, and secondary-click actions for viewing and managing habits.
- Native habit schedule selection for daily, weekday, and custom schedules.
- Repository and stream selection for habits using the issue-style destination picker.
- A dedicated Stats calendar with historical month navigation and daily focus-score heat-map data.

### Changed

- Habit rows now use compact completion/failure controls and a dedicated action menu.
- Habit creation and editing forms provide descriptive schedule subtitles and custom weekday chips.
- The companion now targets daemon protocol version `1.5`.
- Opening the popover now reconciles the companion's functional date with the daemon before rendering date-scoped tabs.
- Calendar navigation cannot move into future months and loads the complete focus-score range for each historical month.

### Fixed

- Removed SwiftUI publishing warnings caused by direct schedule Picker bindings during view updates.
- Habit destination and schedule controls now remain stable while switching options.
- Historical calendar data no longer jumps between dates or resets to an unrelated month when the calendar opens.

### Compatibility

- The daemon must report protocol version `1.5` during handshake.
- The matching daemon must support the existing `habit.create`, `habit.update`, and `habit.delete` IPC methods.
- The matching daemon must support `dashboard.focus_score_range` for the Stats calendar.

## [1.0.0-beta.13] - 2026-08-16

Crona for macOS v1.0.0-beta.13 expands the menu-bar companion into a faster daily-work surface, adds daemon-backed historical Stats data, and prepares the UI for continued feature growth.

### Added

- Manual session logging from issue cards, including date, duration, break, timing, and notes.
- Issue editing and explicit issue deletion flows from the issue action menu and secondary-click menu.
- Away Mode controls in Settings, including rules, adhoc Away mode, and core date-display configuration.
- Date-range focus-score IPC support for the Stats calendar.
- Calendar-based historical Stats browsing with cached daily scores, heat-map treatment, Away-day states, and a return-to-today control.
- Configured date formatting across Issues, Habits, Wellbeing, and Stats surfaces.

### Changed

- The menu-bar popover now keeps Add Issue only on the Issues tab and exposes Stats calendar navigation on Stats.
- Stats, Issues, Habits, and Wellbeing surfaces received denser layouts, aligned metadata, status-specific indicators, and improved liquid-glass controls.
- Away/rest states use positive green treatment consistently across the calendar, Stats, and companion surfaces.
- The floating timer hides while a hard-limit decision popup is active and returns when focus continues.
- Hard-limit prompts and modal input surfaces were repositioned and refined for clearer action-oriented decisions.
- Notifications for Pomodoro session switches and five-second end reminders now remain companion-fallback-only when a companion surface is present.
- Menubar popover dismissal resets the next opening state to Issues and closes any active Stats calendar presentation.
- Menubar and Settings SwiftUI code is organized into dedicated Tabs, Views, Components, and Models modules.

### Fixed

- Stats calendar days now load the complete requested date range instead of jumping between individual dates.
- Stats date navigation remains centered when the Return-to-Today control appears.
- Issue and habit card content no longer overflows the popover or wraps key status controls unexpectedly.
- Menu and card controls now use stable hit targets, hover feedback, and supported macOS SF Symbols.

### Compatibility

- The companion now targets daemon protocol version `1.4`.
- The daemon must support the `dashboard.focus_score_range` date-range event and the manual session/issue mutation methods used by this release.

## [1.0.0-beta.12] - 2026-08-15

Crona for macOS v1.0.0-beta.12 rebuilds Settings around a purpose-built native window shell and makes Crona easier to reach from the menu bar or a global shortcut.

### Added

- A toggle for showing or hiding Crona's menu-bar item.
- An optional global shortcut recorder for opening Settings, with live key feedback while recording.

### Changed

- Settings now use a dedicated translucent sidebar, native traffic lights, and a compact work-area toolbar.
- Opening Crona from the app bundle presents the menu-bar popup when enabled, or Settings when the menu-bar item is hidden.

### Fixed

- The Settings shortcut recorder is surfaced in General settings and clearly confirms the captured key combination.

## [1.0.0-beta.11] - 2026-08-14

Crona for macOS v1.0.0-beta.11 refines the floating timer and hardens wellbeing’s empty-day handling.

### Added

- Configurable floating timer size presets with Compact, Regular, and Spacious layouts.
- A six-dot default-position picker for the floating timer, defaulting to Bottom Center.
- A live floating timer preview in Menu Bar settings.

### Changed

- Compact timer actions now appear inside the timer surface on hover instead of floating outside the panel.
- Floating timer End now presents and restores its inline commit flow reliably.
- Menu-bar popup presentation uses a fixed viewport with stable AppKit ownership and outside-click dismissal.

### Fixed

- A day without a wellbeing check-in no longer appears as an invalid-response error.
- Wellbeing IPC now distinguishes a valid `result: null` from a malformed response.
- Floating timer controls remain clickable and are not clipped in Compact mode.

## [1.0.0-beta.10] - 2026-08-13

Crona for macOS v1.0.0-beta.10 adds daily wellbeing check-ins, an optional floating timer, and fast issue creation directly from the menu bar.

### Added

- A Wellbeing tab for recording and updating today's mood, energy, stress, sleep quality, and note through the daemon.
- An optional floating timer HUD that keeps the active timer visible outside the menu-bar popover.
- A full-surface issue creator for creating issues in a selected repo and stream without opening the terminal UI.
- Flexible estimate entry using the same minute and `HhMmSs` formats accepted by the TUI.
- An option to add newly created issues to today's plan, with a follow-up action to start focus immediately.

### Changed

- Issue creation replaces the menu-bar dashboard with a dedicated navigation surface instead of appearing as a modal over it.
- Repo and stream selection now uses a searchable two-column picker.
- Settings use a consolidated sidebar and detail layout with clearer grouping and system toolbar treatment.
- Menu-bar popup sizing and transitions are coordinated with the native panel to avoid repeated resizing during issue creation.

### Fixed

- Quick-create controls no longer collide with the menu-bar view tabs.
- Expanding destination selection or additional issue fields no longer causes the outer panel to jump between sizes.
- Interrupted issue-creator transitions no longer reveal stale or interactive hidden content.

## [1.0.0-beta.9] - 2026-08-09

Crona for macOS v1.0.0-beta.9 moves break deferral authority into the daemon and refreshes the companion’s release and protocol integration.

### Added

- A dedicated documentation set for the macOS client, covering installation, runtime behavior, development, release process, and troubleshooting.
- A user-facing General setting to hide Crona from the Dock when no app window is open.
- A branded DMG background and checked-in `dmgbuild` layout configuration for release packaging.
- Away Today controls with a dedicated recovery view and daemon-owned live state.
- Historical away-day summaries and red away dates in the Stats calendar.
- Issue Breakdown, Total Time, and Focus Score options for idle menu-bar text.

### Changed

- Daemon startup now treats discovery as a hint instead of a guarantee and can launch the daemon when discovery is missing or stale.
- Daemon launch resolution now follows the core Crona project's candidate order, including repo-local dev binaries and repo-local `go run` fallback.
- Repeated daemon launch failures now latch the companion into the existing connection error state instead of reconnecting indefinitely.
- Dock activation now returns release builds to menu-bar-only mode when the Settings window closes, unless the new Dock preference disables that behavior.
- Release packaging now builds a styled DMG with pinned `dmgbuild` and an isolated virtualenv in CI.
- The companion now targets daemon protocol version `1.3` for the daemon-owned break-deferral handoff.
- The Stats Target card now uses the daemon's estimate-derived `targetWorkedSeconds` value.
- Connected core settings reload from `settings.changed`, popup opening, and app activation.
- Away dates use a non-color calendar marker, localized date presentation, and richer VoiceOver labels.
- The popup adapts Stats animations and calendar contrast to macOS accessibility display settings.
- Release CI builds the Release-optimized test products without launching GUI XCTest infrastructure before importing signing credentials.

### Fixed

- Break deferral now follows the daemon’s five-second warning and authoritative timer transition instead of a companion-side activity timer.
- Alert delivery ACKs now carry the configured break-deferral action and extension seconds.
- Companion-owned per-session deferral caps and obsolete direct deferral requests were removed.
- Activity Guard again requests deferral only after recent keyboard or drag activity while the daemon remains authoritative.
- Live away state no longer remains enabled merely because the current date exists in historical `awayDates`.
- Idle menu-bar metrics remain anchored to today while browsing historical Stats dates.
- Today metrics and focus score update independently, so one failed daemon endpoint no longer leaves unrelated menu-bar values stale.
- Calendar score prefetching no longer overwrites already-cached daily metrics.

## [1.0.0-beta.8] - 2026-08-05

Crona for macOS v1.0.0-beta.8 improves Pomodoro behavior, daemon compatibility, and timer-driven UI reliability.

### Added

- Activity-aware break-screen deferral while typing or dragging, with configurable extension intervals and per-session caps.
- Pomodoro advance actions in the menu-bar popover for starting breaks early, starting focus, and ending breaks.
- A direct installation/update link when the companion detects a daemon protocol mismatch.

### Changed

- Timer projections, break screens, warning indicators, reminders, and contextual end times now follow the daemon's authoritative Pomodoro timeline.
- Notification delivery reconciliation and activation-policy updates are idempotent to prevent permission-related CPU feedback loops.
- The companion now targets protocol version `1.2` and Swift 6 concurrency semantics.

### Fixed

- Repeated notification-permission failures no longer trigger recursive state publications or sustained CPU usage.
- Warning countdowns no longer remain frozen at their initial value after timer transitions.
- Expired Pomodoro sessions no longer show stale end-time projections.

## [1.0.0-beta.7] - 2026-07-29

Crona for macOS v1.0.0-beta.7 is a hot-fix release focused on historical Stats navigation, popup sizing, and release packaging reliability.

### Added

- A month calendar in the menu-bar Stats tab for browsing historical focus summaries.
- Cached focus-score indicators and background prefetching for visible calendar days.

### Changed

- Stats navigation now supports returning directly to today and refreshes data for the selected logical date.
- Long Now and Stats popup content now adapts between fitting and scrolling layouts.
- DMG packaging validates and normalizes the 720x460 background before building.

### Fixed

- Historical Stats navigation no longer requires stepping through days one at a time.
- Release builds no longer use unsupported SwiftUI toolbar visibility modifiers.

## [1.0.0-beta.5] - 2026-07-28

Crona for macOS v1.0.0-beta.5 finishes the beta release polish around window presence and installer presentation, while keeping the daemon recovery and popup work from beta.4 intact.

### Added

- A General setting to keep Crona out of the Dock whenever no full app window is open.
- A branded DMG background asset and `dmgbuild` settings for drag-install releases.

### Changed

- Release builds now re-evaluate Dock visibility when the Settings window or other regular-window presentations close.
- The release DMG now opens with a restrained terminal-like background and curated drag-to-Applications layout generated by `dmgbuild`.

### Fixed

- Beta builds no longer linger in the Dock after the Settings window closes when the Dock-hiding preference is enabled.

## [1.0.0-beta.4] - 2026-07-28

Crona for macOS v1.0.0-beta.4 hardens daemon startup and recovery, smooths the popup surfaces, and establishes the first complete docs and release-notes structure for the repo.

### Added

- A top-level `README`, project `LICENSE`, docs index, and dedicated install, runtime, development, release, troubleshooting, and changelog documents for the macOS client.
- Public release-notes files under `docs/release-notes/` so macOS releases can ship curated release bodies instead of generated GitHub notes.
- Targeted tests covering daemon launch resolution, launch-failure latching, and manual reconnect recovery.

### Changed

- Popup presentation now uses smoother entry and exit transitions for centered, edge, and corner popup surfaces.
- The hard-limit popup positioning and popup shadow treatment have been refined to remove the visible offset and sharp edge artifacts.
- Default daemon binary names now use `crona-daemon` and `crona-daemon-dev`.
- Daemon launch resolution now mirrors the core Crona project by checking sibling binaries, installed binaries, repo-local `bin/` outputs, and repo-local `go run` fallback for development.
- The release workflow now prefers `docs/release-notes/<tag>.md` when publishing GitHub releases, while still falling back to generated notes if no curated file exists.

### Fixed

- Missing or stale discovery no longer leaves the companion passively disconnected when the daemon can be launched locally.
- Failed daemon launches now enter the existing error state and stop background retries until the user manually reconnects.
- GUI launch environments that do not expose Homebrew paths no longer cause false-positive daemon launch attempts through `/usr/bin/env`.
