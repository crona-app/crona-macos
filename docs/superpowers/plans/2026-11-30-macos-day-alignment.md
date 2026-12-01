# macOS Day Alignment Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans for native execution, or superpowers:subagent-driven-development if the user selects delegation. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Migrate every Mac Focus Score surface to protocol-2.0 Day Alignment without misrepresenting missing values or disturbing activity metrics, working-time calendars, Away, or wellbeing.

**Architecture:** New nullable wire DTOs and independent feature models consume daemon-calculated daily rows and period summaries. Popover and Glance get separate alignment caches/lifecycles; Review owns its period states. Existing generic metrics remain a separate data source. The final integration retains Mac's strict protocol handshake and requires 2.0.

**Tech Stack:** Swift 6, SwiftUI/AppKit, Combine, Swift Charts, existing Unix-socket IPC and XCTest fake daemon.

**Spec:** `docs/superpowers/specs/2026-11-30-macos-day-alignment-design.md`; also read the two linked core Day Alignment documents. Core work is implemented at `63bbd82b` and is not part of this Mac plan. Handoff reconciliation on 2026-12-01 pins `day_alignment_v2`; the current core handoff and implemented shared types supersede earlier planning assumptions.

## Global constraints

- Planning only until the user approves the Mac design and execution method. Do not change product code, protocol requirements, release metadata, or tags in this planning task.
- Before final integration, verify `shared/types/day_alignment.go`, method constants, real JSON fixtures and daemon protocol 2.0 against core `63bbd82b` (or explicitly review later changes). Pin `day_alignment_v2`, informational overlap_counted_once, and summary reasons/boundaryBasis/provisional. Do not silently adapt incompatible field changes.
- Never call legacy Focus Score and relabel it Alignment. Never coerce missing combined/components to zero or average rounded day scores in Swift.
- New feature state belongs in dedicated models, owned by `CompanionAppState` as `private(set) lazy var`; no new root @Published feature fields.
- Observe nested models directly in views; keep weak callbacks. Preserve independent popover/Glance date and draft state.
- Keep files within 500 lines. Existing oversized files are not refactor targets: extract NEW alignment behavior into new files/types, and limit old files to wiring/replacing obsolete score code.
- Do not change generic metrics accounting, scoring arithmetic, timer behavior, wellbeing, stored preference raw values, worked-time heatmap, or green Away presentation.
- Keep 1.1.0-beta.9/build 27 unchanged. Do not tag, publish, push or modify the core/TUI repository.
- Intermediate task commits are an integration branch, not independently releasable migrations. Commit task work only within the execution workflow the user approves.

## Review focus

1. Null vs measured zero and future/away/partial/unknown states through JSON, calendars, menu bar and Review (Tasks 1, 3–5).
2. Late responses after range/settings changes, reconnect or Glance dismissal cannot resurrect old scores/colors (Tasks 2, 4–5).
3. Missing methods, errors or malformed alignment rows do not erase metrics or leave permanent loading states (Tasks 1–3).
4. Period averages use daemon summaries and contiguous assessed chart series; missing days never become connecting lines (Task 5).
5. Existing saved score/time choices, green Away precedence and worked-time palette survive migration and external settings changes (Tasks 3–4).

## Starting map

Current live consumers are `PopoverStatsService`, `CalendarActivityLoader`, `DailyStatsSummaryView`, `DailyStatsPresentation`, StatsTabView, GlanceDayPanes, CalendarDayPresentation/CalendarMetricView, ReviewModel/ReviewView, MenuBarTextFormatter and StatusBarService. Existing legacy score fields are nonnullable and include targetWorkedSeconds; they cannot hold the new contract safely.

`PopoverStatsService` currently couples day score/metrics loads in one throwing operation, lacks scoring-settings cache invalidation, and synthesizes calendar score summaries. Review filters missing points out of a single line series, which can bridge gaps. Both must change deliberately, with regression coverage.

Use this base unit command, appending a focused class selector during RED/GREEN:

```sh
xcodebuild -project crona.xcodeproj -scheme crona -configuration Debug \
  -derivedDataPath /private/tmp/crona-macos-alignment-dd CODE_SIGNING_ALLOWED=NO \
  test -destination 'platform=macOS' -only-testing:cronaTests
```

---

### Task 1: Add the planned wire contract and strict decoding tests

**Files:**
- Create `crona/IPC/CronaDayAlignmentModels.swift`, `crona/IPC/CronaDaemonClient+DayAlignment.swift`.
- Create `cronaTests/DayAlignmentProtocolTests.swift`.
- Extend `cronaTests/TestDaemonSupport.swift` with shared fixtures/suspension/error controls; do not add a second fake transport.

**Interfaces:**
- `CronaDayAlignmentDay: Codable, Equatable, Identifiable` with the exact day fields in the design; `id` is date. `score: Int?`, `planPercent/rhythmPercent: Double?`; preserve the four timeline-bound strings, including legitimately empty work-window bounds when boundaries are missing.
- `CronaDayAlignmentSummary: Codable, Equatable` with exact period fields, nullable percentages/score and assessed-day counters. Preserve `algorithmVersion`, `reasons`, `boundaryBasis` and `provisional`. Decode null summary reasons as an empty list; the actual Go aggregate leaves an empty reason slice nil.
- Status/reason decoding preserves unknown raw strings for conservative presentation; a future status is not an assessed result.
- `CronaDaemonClient.dayAlignmentRange(start: String, end: String) async throws -> [CronaDayAlignmentDay]` uses `dashboard.day_alignment_range` and `CronaDateRangeQuery`.
- `CronaDaemonClient.dayAlignmentSummary(start: String, end: String) async throws -> CronaDayAlignmentSummary` uses `dashboard.day_alignment` with date-only query parameters.

- [ ] Write `testAlignmentMethodsSendDateOnlyEnvelopes`, `testAlignmentDecodesZeroSeparatelyFromNull`, `testAlignmentDecodesPartialAndIncompleteRows`, `testUnknownStatusAndReasonDecodeSafely`, and `testAlignmentErrorsPropagate`. Pin 75/100/88, assessed zero, partial/null, `workDataComplete=false`, explicit reasons and empty missing-window bounds.
- [ ] Add summary fixture coverage for `algorithmVersion=day_alignment_v2`, all sample counts, null summary score/reasons, boundaryBasis/provisional, fractional component values and a valid assessed overlap_counted_once result. Verify valid absence does not fail decoding, but missing required booleans/counts or malformed JSON does.
- [ ] Run the base unit command with `-only-testing:cronaTests/DayAlignmentProtocolTests`; observe the missing-feature failure.
- [ ] Implement only the DTOs/client extensions and shared fake support. Use the implemented shared types and core handler/e2e fixtures now available. Pin the extra summary fields and null reasons; do not reuse draft v1 overlap fixtures.
- [ ] Re-run focused tests to PASS; commit `Add Day Alignment IPC models and methods`.

### Task 2: Isolate alignment state, cache and invalidation

**Files:**
- Create `crona/Features/DayAlignment/Models/DayAlignmentModel.swift`, `DayAlignmentLoadState.swift`, `DayAlignmentCache.swift`, `DayAlignmentInvalidation.swift`.
- Modify `crona/App/CompanionAppState.swift` for composition only and `crona/Features/Glance/GlanceModel.swift` for lifecycle wiring.
- Modify the CoreSettingsService section of `crona/Services/AlertSettingsService.swift` for queued fresh settings reconciliation.
- Create `cronaTests/DayAlignmentModelTests.swift`, `DayAlignmentCacheTests.swift`, `CoreSettingsRefreshTests.swift`.
- Extend TestDaemonSupport's request holding/resume controls for both new endpoints.

**Interfaces:**
- `DayAlignmentLoadState`: idle, loading, loaded(CronaDayAlignmentDay), failed(String). A loaded row with nil score is loaded, not missing/loading.
- `DayAlignmentModel(connection: DaemonConnectionService, reconcileSettings: @escaping @MainActor () async -> Bool)` exposes published `selectedState`, `todayState`, `cacheRevision`, computed selected/today day, `state(for date: String)`, `select(date: String) async`, `refreshToday() async`, `prefetch(dates: [String]) async`, `setCalendarDates(_ dates: [String]) async`, `clearCalendarDates()`, `setActive(_ active: Bool)`.
- New cache retains three browsed months plus selected/today dates. Unknown requested rows are errors; an explicit no-work row is retained normally.
- Compose separate `dayAlignment` and `glanceAlignment` lazy models in app state. Popover instance stays active while menu bar/Stats needs current-day data; closing only the popup must not stop the menu-bar score. Glance activates/deactivates its own instance with its existing presentation lifecycle and clears it on close.
- A request key contains connection generation, scoring-settings generation, operation slot (selected/today/calendar) and requested date/range. Selected/today/calendar requests have independent sequence IDs so one cannot cancel an unrelated slot. Every completion compares the key before writing ANY field/cache/revision/error.
- Invalidation observes implemented settings/plan/session events, reconnect and logical-day rollover. Check core constants/payloads before choosing event names. Settings invalidation clears data immediately, waits for core settings reconciliation, then refreshes. Register the current calendar dates and refetch them automatically after settings/plan/session invalidation, even if the visible date strings do not change. Clear that registration on calendar disappearance. Unknown historical impact clears all alignment rows; no per-timer-tick scoring poll. Include data.reset, day.start, published daemon timezone changes and app activation in revalidation.
- Add `CoreSettingsService.refreshAfterChange() async -> Bool` and make its settings.changed handler use it. A settings generation/dirty-follow-up rule suppresses pre-change replies, schedules a fresh get_all after any in-flight older read, coalesces further changes, and resolves waiters only with a current response or failure. Root closures weakly invoke this barrier. A failed barrier produces an alignment unavailable/error state, not a silently reused score. The constructor callback is required; tests explicitly supply a barrier.

- [ ] Write model tests for exact selected-day matching, loaded partial/no-work/null rows, missing requested row, independent today/historical selections and batch range cache merges.
- [ ] Write held-response tests: select A then B; settings change during a request; reconnect during a request; close Glance during a request; change a retained historical plan. Old completions cannot update state or reintroduce colors. Simulate the actual settings event ordering, not only an explicit refresh call. Hold a settings.get_all response captured before a change, then post settings.changed; the old snapshot must not publish, a follow-up get must run and the alignment request must wait. Test repeated changes, final-fetch failure and all waiting models.
- [ ] Test an unchanged registered month after settings/plan invalidation: it automatically reloads and repopulates; a month closed during the barrier must not refetch. Also test a simultaneous selected-day/today request does not suppress an unrelated calendar result.
- [ ] Write cache pruning and activity tests, including menu-bar today refresh while popup is closed, no fetches/cache repopulation after inactive Glance, and independent popover/Glance dates.
- [ ] Run focused `DayAlignmentModelTests`, `DayAlignmentCacheTests` and `CoreSettingsRefreshTests` to RED, implement the interfaces, and re-run to PASS.
- [ ] Commit `Add isolated Day Alignment state and cache invalidation`.

### Task 3: Migrate daily summaries and the menu bar

**Files:**
- Create `crona/Features/DayAlignment/Models/DayAlignmentPresentation.swift`, `crona/Features/DayAlignment/Views/DayAlignmentFactsView.swift`.
- Create `crona/Features/MenuBar/Models/MenuBarAlignmentBinding.swift` for the status-item subscription bridge.
- Modify `crona/Services/PopoverStatsService.swift`, `crona/Services/PopoverStatsService+ReasonPresentation.swift`, `crona/Services/StatsSnapshotCache.swift` only as obsolete score dependencies require.
- Modify `crona/Features/MenuBar/Components/DailyStatsSummaryView.swift`, `crona/Features/MenuBar/Models/DailyStatsPresentation.swift`, `crona/Features/MenuBar/Tabs/StatsTabView.swift`, `crona/Features/Glance/GlanceDayPanes.swift`.
- Modify `crona/Shared/MenuBarTextFormatter.swift`, `crona/Platform/StatusBarService.swift`, `crona/Services/PreferencesService.swift`, `crona/Features/Settings/Views/MenuBarSettingsView.swift`.
- Create `cronaTests/DayAlignmentPresentationTests.swift`, `cronaTests/MenuBarAlignmentTests.swift`; update affected daily stats and refresh tests.

**Interfaces:**
- `DayAlignmentPresentation(state: DayAlignmentLoadState)` exposes score text/fraction, component text, ordered plain reasons, provisional/basis help and assessed status. Only an assessed combined value has a progress fraction. Missing-boundary help links/explains Start and End of Day settings. Component wire percentages are 0–100; show whole percentages in gauges as the TUI does, retain precision in the model, and never feed display rounding back into aggregates. Display Alignment, Plan and Rhythm in separate half-circle gauges, with a second row for the independent Worked/Issues/Habits facts. Missing components have a dash and no progress fill.
- Presentation color recommendation: assessed <45 low/red, 45..<75 yellow, >=75 green; these are display thresholds, not a second scoring formula. Unknown/malformed states have no scored color.
- Change DailyStatsSummaryView to consume alignment state separately from optional generic metrics; never require both endpoints for the entire panel to render. It shows separate Alignment/Plan/Rhythm gauges plus independent activity totals/Issues/Habits. Its live-day copy is `Today so far · finished sessions only`; show ordered actionable reasons and the informational overlap note, without repetitive assessed-day or technical-basis metadata. Remove the legacy score-derived target/remaining work and break-ratio advice. DailyStatsPresentation becomes metrics-only.
- Remove selected/today legacy score RPC calls from PopoverStatsService and migrate its daily/menu-bar consumers. It becomes a metrics service/cache; failed alignment cannot blank it. Keep transitional snapshot score fields/merge/reason helpers only while the still-compiling calendar call sites need them; Task 4 removes those fields and helpers with their last consumers. Keep legacy wire/client DTOs only for deliberate compatibility tests. Every task commit must compile; do not remove referenced fields ahead of their consumers.
- Rename menu-bar Swift case to `dayAlignment` with explicit raw value `focusScore`; title becomes Day Alignment. `MenuBarTextFormatter.statusItemTitle` consumes today alignment load state: assessed 0 is `0`, loaded unavailable/error is `—`, initial loading is `…`, and existing Away/offline/active-timer precedence stays intact.
- `MenuBarAlignmentBinding(model:onChange:)` owns a Combine subscription and a weakly wired callback to `StatusBarService.updateStatusItem()`. StatusBarService owns that bridge, not new alignment feature state. Views directly observe the appropriate alignment model.

- [ ] Write presentation tests for 88 with Plan 75%/Rhythm 100%; assessed 0; partial valid plan or rhythm; no work; Away; future; unknown status; unioned overlap with an assessed score and informational note; unlocated/incomplete work with conservative missing values; live-day copy and historical current-settings help. Missing values never create green/full rings or break recommendations. Overlap_counted_once alone must not clear a score or either component.
- [ ] Test independent metrics/alignment endpoint failures, retry, and complete generic totals vs explicitly incomplete alignment quantities. No `targetWorkedSeconds` fallback survives.
- [ ] Test every menu-bar display/idle mode and saved raw-value decoding, null/zero, Away precedence, active timers, disconnected state and automatic today updates while popup is closed.
- [ ] Run focused presentation/menu-bar/daily-stats/refresh tests to RED; implement narrow view/service wiring and new presentation types; re-run to PASS.
- [ ] Commit `Show Day Alignment in Stats Glance and the menu bar`.

### Task 4: Migrate shared calendars without changing time or Away behavior

**Files:**
- Modify `crona/Features/Calendar/CalendarMetric.swift`, `CalendarActivityLoader.swift`, `CalendarDayPresentation.swift`, `CalendarMetricView.swift`.
- Modify `crona/Features/Glance/GlanceCalendarPane.swift`, `crona/Features/MenuBar/Tabs/StatsTabView.swift`, `crona/Features/Settings/Components/CalendarSettingsCard.swift`, and core-settings enum defaults in `crona/IPC/CronaDaemonModels.swift`.
- Update `cronaTests/CalendarDisplayTests.swift`, `CalendarAwayTests.swift`, `CalendarHeatmapTests.swift`; create `cronaTests/CalendarAlignmentTests.swift`.

**Interfaces:**
- `CalendarMetric.dayAlignment = "focus_score"`; its title is Day Alignment. Preserve `workedTime = "working_time"` and shared daemon settings.patch keys.
- `CalendarDayPresentation` takes the selected metric, generic metrics snapshot, alignment load state and existing local Away override. Daemon status Away OR a valid current/recorded Away rule suppresses all score/time data. Future dates remain disabled independently of returned data.
- CalendarActivityLoader loads only generic metrics. The scope's calendar task calls `await alignment.setCalendarDates(visibleDates)`; its onDisappear calls `clearCalendarDates()`. The model refetches registered ranges after invalidation, independent of SwiftUI task identity. Eliminate synthetic CronaFocusScoreSummary creation; remove transitional snapshot score fields/merge/reason helpers and migrate/remove any remaining legacy calendarSelectionCard helper in the same compiling change.
- Score label/heat comes only from assessed combined alignment, including true zero with low/red color. Loaded no-work/partial has a neutral dash, not a spinner or activity heat. Errors show unavailable/retry help. Future cells stay blank. Time mode uses the unchanged workedSeconds pipeline and existing green/yellow/red scale.

- [ ] Write rendering-model tests for assessed 88/0, partial/null, loaded no-work, error, future, unknown status and Away with populated metrics plus stale alignment. Assert zero's color differs from absent values.
- [ ] Assert existing stored `focus_score` and `working_time` settings round-trip through core settings, UI titles are updated, and an external settings.changed event refreshes BOTH calendars without opening Settings.
- [ ] Test failed alignment + successful metrics, failed metrics + successful alignment, week/month range changes and old scoring-generation results. Keep all existing work-time color-stop/contrast and green Away tests passing.
- [ ] Run focused Calendar* tests to RED; implement; re-run to PASS. Manually check both view refresh paths when changing the observed nested model.
- [ ] Commit `Use nullable Day Alignment in activity calendars`.

### Task 5: Migrate Review summaries comparisons and chart gaps

**Files:**
- Create `crona/Features/Library/Models/ReviewAlignmentModel.swift`, `ReviewAlignmentLoadState.swift`, `ReviewAlignmentSeries.swift`, `crona/Features/Library/Views/ReviewAlignmentSection.swift`.
- Modify `crona/Features/Library/Models/ReviewModel.swift`, `crona/Features/Library/Views/ReviewView.swift`, and root composition in `crona/App/CompanionAppState.swift`.
- Create `cronaTests/ReviewAlignmentTests.swift`, `ReviewAlignmentSeriesTests.swift`; update ReviewModelTests and ReviewChartTooltipTests as needed.

**Interfaces:**
- `ReviewAlignmentModel(connection:reconcileSettings:)` receives the same injected fresh-settings barrier as Task 2 and owns published daily/current-summary/previous-summary load states and matching ranges; `refresh(range: ReviewRange) async`, `invalidate()`, `setVisible(_ visible: Bool)` implement independent loading and generation checks.
- Define `ReviewAlignmentLoadState<Value: Equatable>` with idle/loading/loaded(Value)/failed(String). Model properties are `daysState: ReviewAlignmentLoadState<[CronaDayAlignmentDay]>`, `summaryState` and `previousSummaryState: ReviewAlignmentLoadState<CronaDayAlignmentSummary>`, plus `loadedRange: ReviewRange?`. Each state is independently published and associated with its request key.
- Root lazy `reviewAlignment` is injected into ReviewModel via an optional injectable constructor argument (root always supplies it; tests can supply an isolated instance). ReviewView/ReviewAlignmentSection directly observe the SAME instance.
- Current range uses dayAlignmentRange + dayAlignmentSummary; previous matching elapsed range uses dayAlignmentSummary. Publish and retry these independently so a previous-period failure cannot hide current data. Summary score/counts/components come from daemon; reject unsupported algorithm versions as unavailable.
- `ReviewAlignmentSeries` maps all requested date rows into points carrying a contiguous-run ID. A missing/away/partial/future row ends the run. Swift Charts LineMark uses run ID as the series; PointMark plots assessed zero normally. Hover status and components follow the same presentation rules.
- Show current/previous assessed-day counts and component assessed-day counts. Percentage-point delta exists only for matching loaded summaries with nonnil scores. Keep Work's existing generic daily average and separate plan/estimate comparisons unchanged.

- [ ] Test 0 and 100 on different-duration days with daemon summary 50: headline remains 50, not a time-weighted value. Pin raw daily 0.5/1.5 rounding fixture to daemon summary 1 rather than averaging rounded displayed scores into 2.
- [ ] Test previous-period failure/retry, null/current/previous values, all-away/no-work periods, component sample counts and unsupported algorithmVersion. Assert no legacy focus-score requests.
- [ ] Test series segmentation for assessed/partial/assessed, assessed/Away/assessed, future and omitted requested rows. Hover displays reasons/known-incomplete quantities; no fabricated zero or connecting line crosses a gap.
- [ ] Test range and settings changes while all three endpoint responses are held; stale responses never replace new summary/chart/error/count state. Closing Review cancels publication without blocking other Review sections.
- [ ] Run focused ReviewAlignment*, ReviewModel and tooltip tests to RED; implement, re-run to PASS; commit `Migrate Review to Day Alignment summaries and gaps`.

### Task 6: Switch protocol and document the migration

**Files:**
- Modify `crona/Config/CronaProtocolVersion.swift`, `cronaTests/DaemonProtocolTests.swift`, `cronaTests/DaemonConnectionTests.swift`.
- Modify `docs/runtime.md`, `docs/release.md`, `docs/changelog.md`; reconcile `docs/release-notes/v1.1.0-beta.9.md` before release.
- Add protocol-2.0 response fixtures to the shared fake or per-feature fixture files.

**Interfaces:**
- Set CronaProtocolVersion.current to `2.0`, preserving the current exact-match handshake. Keep the existing handshake policy; do not add old-daemon support, capability/version probes or compatibility-range logic.
- Missing alignment RPC on an advertised 2.0 connection is a feature unavailable/retry error, not a silent legacy fallback or fabricated result. Treat it as an ordinary request failure; do not add a specialized old-daemon capability screen.
- Documentation explains Plan/Rhythm equal weighting, null/zero, ended-work/provisional state, Away exclusion, unweighted daily period means and current-settings history. Released beta.8 notes stay intact. Do not change release version/build, commit release tags or publish.

- [ ] Before changing the gate, compare DTOs against the implemented v2 core source and replay real JSON fixtures, including summary null reasons and assessed overlap_counted_once. Confirm kernel.info reports 2.0 in the runtime selected for integration validation.
- [ ] Write compatibility tests and run to RED, then set 2.0. Verify the existing mismatch message is preserved, ordinary request-error behavior, fake daemon handshake and all v2 nullable/informational-reason fixtures. Make direct calls to the new methods without extra capability probes.
- [ ] Search active app consumers for `dashboardFocusScore`, `CronaFocusScoreSummary`, `targetWorkedSeconds`, `needs_breaks`, `overextended`, `Focus Score`, and `Focus score`. Only intentional legacy compatibility helpers/tests or historical docs may remain; record each exception.
- [ ] Update Unreleased docs and explicitly reconcile beta.9 preparation text with whichever protocol the actual release will require. Keep current version/build/tag metadata untouched.
- [ ] Run focused daemon/contract tests to PASS and commit `Require protocol 2.0 for Day Alignment`.

### Task 7: Verify the integrated Mac flows against a real 2.0 daemon

**Files:** only focused fixes, tests and validation records discovered by these checks.

- [ ] Run the full base unit command and `git diff --check`. Build Debug using `xcodebuild -project crona.xcodeproj -scheme crona -configuration Debug -derivedDataPath /private/tmp/crona-macos-alignment-dd CODE_SIGNING_ALLOWED=NO build`. Record actual results; resolve failures before completion claims.
- [ ] Launch ONLY `/private/tmp/crona-macos-alignment-dd/Build/Products/Debug/crona.app`; identify processes by exact bundle/executable path. Do not select/quit/control an installed production app by display name.
- [ ] With deterministic daemon fixtures, capture Stats/Glance summaries, both week/month calendars, Review, menu bar and settings titles for 88 (75/100), assessed 0, no work, partial/no plan, missing boundaries, incomplete work, green Away with stored work, and future. Confirm labels, accessibility, no spinners for loaded absent values, and no Review lines across gaps.
- [ ] Check selected-date changes, Glance close/reopen, menu bar refresh with popup closed, offline/reconnect and protocol mismatch. Use isolated preferences for tests; do not save test sessions/check-ins into live data.
- [ ] Hold a response, change boundary/timezone settings externally, then release the old response. Confirm old score colors never return and historical-basis help remains accurate. Repeat with a retained plan edit and session amendment.
- [ ] Inspect Light/Dark mode, Reduce Motion/Increase Contrast and narrow calendar cell widths. Preserve the verified time gradient and existing green Away shade.
- [ ] The core source implements 2.0; if a runnable 2.0 daemon is unavailable in the validation environment, report fake/presentation tests separately and leave real integration validation pending. Do not claim verified runtime migration.
- [ ] Review the whole diff against the design; request an independent review before integration. Fix only findings supported by code/evidence, then commit final fixes with a concrete subject. No merge, push, tag, beta bump or release without user instruction.

## Self-review and handoff

Each review-focus item is owned by explicit tests above. The builder review identified fresh-settings and unchanged-visible-range invalidation gaps; Task 2 now defines an injected queued barrier, regression tests, and automatic registered-range reloads. Transitional legacy fields stay only until their final compiling consumer migration in Task 4. Shared field/method names match the core plan, and Review aggregates use the summary endpoint rather than invented client math. Generic metric totals, raw preference keys and worked-time colors have explicit regression protection. The core handoff now requires direct protocol-2.0 use without legacy probes/fallback; retain the existing Mac handshake rather than adding old-daemon support.

Recommended execution: **native**, because the DTO, feature models, daily UI and Review share contracts, with one independent whole-integration review before shipping. Delegated per-task execution is available if the user prefers it. Ask for design/plan review and execution choice before product changes; planning does not imply implementation approval.

## Independent builder check

A fresh macOS reviewer checked the design and task interfaces. The initial review identified the two Task 2 gaps recorded above; after revision, the reviewer reported no important unanswered questions. Product implementation remains pending user review. The subsequent handoff amendments below were checked against implemented core source; this sentence does not claim a new independent review of those amendments.

## Core handoff amendments (2026-12-01)

- Core `63bbd82b` implements protocol 2.0 and `day_alignment_v2`; it is no longer a pending source dependency. Runtime verification still requires actually running that daemon.
- Located overlap is counted once, with planned attribution if any overlapping issue is planned. Pin assessed overlap fixtures and the informational `overlap_counted_once` note; do not retain obsolete overlap-invalidates-score expectations. Unlocated-work rules remain conservative.
- Summary decoding includes reasons (possibly null), boundaryBasis and provisional. Unknown informational reason text does not itself invalidate an assessed score.
- Match the three separate TUI gauges and concise live-day copy. Use 45/75 display color thresholds, not the earlier proposed 50/80 thresholds.
- No compatibility probes, legacy fallback or new old-daemon UI. The existing Mac handshake stays in place and its required protocol becomes 2.0 as the final migration step.
- No product code, beta metadata, core repository files, commits or tags were changed during this handoff reconciliation.
