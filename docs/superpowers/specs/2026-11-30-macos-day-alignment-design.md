# macOS Day Alignment integration

Status: proposed Mac integration for review. The user requested a plan; this document does not authorize implementation, release, tagging, or a beta bump.

## Source contract

Read the core design and implementation plan first:
- `../../../../crona/docs/superpowers/specs/2026-11-30-day-alignment-design.md` (relative to this file).
- `../../../../crona/docs/superpowers/plans/2026-11-30-day-alignment.md`.

Reconciled on 2026-12-01 against `/Users/sm2101/Projects/crona/crona/.handoff/2026-11-30-day-alignment.md` and core commit `63bbd82b`. Core protocol 2.0 and the alignment RPCs are implemented. The authoritative wire types are `shared/types/day_alignment.go`; the algorithm is `day_alignment_v2`. The handoff is ignored by Git, so this document records its material decisions rather than relying on it as a portable artifact. The handoff's no-Mac boundary describes the core task; this separate Mac integration plan was explicitly requested by the user.

## Intent and scope

Migrate the Mac's Stats dashboard, Glance Day Summary, both activity calendars, Review chart/period totals, and menu-bar score option to Day Alignment. It describes recorded attention to the retained daily plan and configured work window, not productivity, work volume, break compliance, or recovery.

The core owns all calculations. Mac decodes, caches, formats, and presents the results. Do not calculate an alternate score from existing metrics, estimates, check-ins, or completion counts.

## Proposed approach

1. Rename the old score or coerce alignment into `CronaFocusScoreSummary`: rejected. It retains misleading required values, break advice, target-work fields, and zero fallbacks.
2. **Recommended:** dedicated alignment wire types, feature models and presentation; retain generic metrics independently. Migrate all current score consumers in one integration branch. This costs explicit wiring but preserves absence, status, and interpretation throughout the UI.
3. Migrate only calendars first: rejected for release. Stats, Review, Glance, and menu bar would disagree about the same day. Intermediate task commits are acceptable on the integration branch, not as separately released behavior.

These are planning recommendations, not additional user-approved product requirements.

## Wire and semantic requirements

- New methods: `dashboard.day_alignment_range` for daily rows (including a single date), and `dashboard.day_alignment` for period summaries. Date-only parameters; no repository/stream/issue filters.
- Day fields: date; nullable integer score and floating planPercent/rhythmPercent; status/reasons; workedSeconds, plannedWorkedSeconds, insideWindowSeconds, unlocatedWorkSeconds; provisional, workDataComplete; boundaryBasis/timezone and reportStart/reportEnd/windowStart/windowEnd strings.
- Summary: startDate/endDate, nullable score/components, assessedDays/planAssessedDays/rhythmAssessedDays/awayDays/unassessedDays/futureDays, status, algorithmVersion, reasons, boundaryBasis, provisional. No targetWorkedSeconds. Summary reasons can be JSON null when empty; decode null as an empty list.
- Status: assessed, partial, not_assessed, away, future. Reasons: away, future, no_work, no_plan, missing_boundaries, unlocated_work, overlap_counted_once, preserving daemon order. overlap_counted_once is informational, not an unavailable-score reason.
- Preserve null independently from a measured 0. A true assessed zero draws zero and receives low-score color; absent combined draws a dash without a progress fill or score heatmap.
- Combined is the daemon's rounded 50/50 Plan/Rhythm result. Period score is the daemon's unweighted DAILY mean; never average rounded daily scores or weight by worked time in Swift.
- Unknown statuses/reasons must decode without crashing. Unknown statuses are unassessed; unknown reasons retain their raw value and do not by themselves invalidate an otherwise assessed score. Do not treat every reason as a missing component. Missing required fields, malformed nonempty bounds or a missing requested day are errors, not a fabricated no-work day. Empty windowStart/windowEnd are valid when missing boundaries make the work window unavailable.
- Located overlapping work is unioned by wall-clock time: shared seconds count once for Worked and Rhythm, and as planned if any overlapping active record belongs to that day's retained plan. Mac displays the daemon result and the informational note `overlapping time counted once`; overlap alone does not hide the score. Conservative incomplete/unlocated rules still apply.
- Ended work only. A current-day result is provisional, not live timer progress. Active timer displays remain independent.
- Current boundaries/timezone are applied to history. Contextual help says history can change when those settings change. Do not implement timezone splitting, DST resolution or boundary math in Mac.

## Composition and state

New `DayAlignmentModel` owns per-date states, today, bounded month cache, per-request-slot generations and errors. Its initializer takes a `reconcileSettings` async callback; root composition supplies a weak callback to the core-settings fresh-read barrier. Compose separate popover and Glance instances as `private(set) lazy var dayAlignment` and `glanceAlignment` in `CompanionAppState`; no new root @Published feature fields. Glance owns its visibility/selected-date lifecycle through its existing model.

A separate `ReviewAlignmentModel` owns daily rows and current/previous period summary states. Compose it in the app root and inject the same instance into ReviewModel/ReviewView. Do not use a popover-selected date as Review state. Tests may inject their own model.

Views reading a nested model/service hold it as @ObservedObject. Root forwarding alone is insufficient. The menu bar must explicitly subscribe to the today-alignment model through StatusBarService's existing lifecycle; app-state forwarding is not added for this feature.

PopoverStatsService and StatsSnapshotCache continue to serve generic activity metrics. Remove live legacy-score calls/fields from that path after migration. CalendarActivityLoader becomes metrics-only; new alignment ranges load separately. Never mirror new data into a legacy score struct.

## Display contract

| State | Main score | Components | Calendar score shading |
| --- | --- | --- | --- |
| Assessed, including 0 | Number / 100 | Plan and Rhythm percentages | Yes; zero is low/red |
| Partial | — | Available component(s), missing reason | None |
| Not assessed | Not assessed / — | Plain reason, no fabricated component | None |
| Away | Walking icon + Away | None in calendar | Distinct existing green Away treatment |
| Future | Blank / disabled | None | None |
| Loading / request error | Loading / unavailable with retry | No stale current-settings result | None |

- Full Stats/Glance summary uses separate half-circle gauges for Alignment, Plan and Rhythm. Missing values show a dash rather than a filled gauge. Use a three-gauge row with activity facts/Issues/Habits below so compact Mac layouts remain readable.
- For a provisional current day, show `Today so far · finished sessions only`. Show actionable reasons and `overlapping time counted once` when present. Keep historical current-settings explanation in contextual help; do not add daily `1 assessed day(s)`/technical-basis metadata clutter. Review keeps useful period sample counts.
- Replace the old score-dependent Worked gauge with a plain recorded-work total; keep Issues/Habits gauges and session facts. Do not infer a work target from the alignment DTO. Remove the old work/(work+break) percentage and needs-breaks/overextended advice from the alignment presentation.
- Generic metrics and alignment seconds are different pipelines. Keep metrics totals clearly separate. If alignment reports workDataComplete=false, any alignment-specific quantity must say `known recorded work`/`incomplete`; do not replace generic totals with incomplete alignment seconds.
- Existing calendar storage key `focus_score` becomes visible `Day Alignment`; `working_time` is unchanged. Both calendars use the new daily result for score display, and existing metrics.range for time.
- Keep the 0–8h green, 16h yellow, 24h red worked-time gradient and strengthened appearance-aware contrast unchanged. Preserve date navigation, week/month layout, green Away override, selection, and future restrictions.
- Preserve existing menu-bar preference raw value `focusScore`, rename its title Day Alignment. Display assessed number, `—` for a loaded unavailable result, and Away precedence as today. No fallback to legacy score or a misleading 0.
- Review introduces period alignment score/components and assessed-day counts; compare current/previous daemon summaries only when both have matching loaded ranges. Delta is percentage points, unavailable when either score is null. Give each contiguous assessed run a separate Swift Charts series, so no line crosses away/partial/future/missing days. Assessed zero remains plotted.

## Cache invalidation and failures

Each request is scoped by selection/range, its operation slot (selected/today/calendar), scoring-settings generation and connection generation. Independent request slots must not cancel one another. On relevant settings, retained-plan or recorded-session changes, clear dependent alignment values and increment generation BEFORE fetching; ignore late responses. Re-read current settings before accepting a settings-triggered replacement result. Add `CoreSettingsService.refreshAfterChange() async -> Bool`: it marks in-flight reads obsolete and queues/coalesces a follow-up fetch after the change; it cannot merely await a pre-change refresh task. Discard obsolete settings responses, and resume all waiters only with a fresh result or explicit failure. Each alignment model receives this barrier by injection; failed reconciliation becomes an alignment error, with no stale scored result. Visibility cancellation prevents dismissed Glance from repopulating caches. Retain bounded caching (three months plus protected current/selected dates).

Register the visible calendar date set in each scope's alignment model. Invalidation remembers that registration and automatically refetches it after settings reconciliation, even when the date strings did not change. Calendar disappearance clears registration and cancels its range request; Glance deactivation clears the full scope.

Use actual daemon events: settings.changed, issue create/update/delete and plan mutation notifications the implemented core emits, session.ended and session.history_changed, data.reset, reconnect, published daemon timezone changes and logical-day rollover (day.start). Revalidate on app activation, since local settings/timezone metadata can change while inactive. Verify exact event constants during implementation; do not invent an event name. When an affected historical date cannot be derived, invalidate all alignment cache entries. Do not continually recompute ended-only alignment on each active timer tick.

Endpoint failure must not blank working-time calendars, wellbeing, plan, estimates or generic activity totals. A daemon claiming 2.0 but missing an alignment method produces an explicit unavailable/retry state, with no legacy fallback.

## Compatibility and release decision

Target protocol 2.0 directly. Preserve the Mac's existing exact-match global handshake, changing its constant when integration is complete. Do not add capability/version probes, legacy fallback or old-daemon compatibility UI. Ordinary request errors still show the existing unavailable/retry behavior. A broader Mac compatibility-range policy is outside this work.

Do not enable the new protocol requirement merely to rename the old calculation. Final runtime validation requires an implemented protocol-2.0 daemon and pinned real endpoint fixtures. The source dependency is now available; confirm the runtime being tested actually runs that 2.0 build before claiming end-to-end validation. Keep beta.9/build 27 and existing release tags unchanged. Add Unreleased migration notes and explicitly reconcile the prepared beta.9 compatibility notes before release.

## Non-goals

No daemon/TUI implementation changes, scoring formulas in Swift, legacy-endpoint removal, new intention fields, timer behavior changes, metrics accounting changes, wellbeing redesign, historical settings storage, broad refactors, tag creation or publishing.

## Validation and review

Test wire null/zero and exact method names; all visible statuses; independently loaded metrics; stale settings/range responses; current/previous summary counts and rounding; Review gaps; Away override with cached data; root-vs-nested observation and visibility lifecycle. Add fake responses to TestDaemonSupport, using DaemonTestCase and isolatedPreferences.

Capture the exact Debug bundle's Stats, Glance, week/month calendars, Review, and menu bar with seeded assessed 88, assessed 0, partial, no-work, Away, incomplete work and future dates. Exercise an external boundary/settings change while a request is held. Run focused tests, full cronaTests, build and git diff --check. Document the absence of a real 2.0 daemon as a runtime-validation gate, not a passing integration result.

## Handoff reconciliation (2026-12-01)

The previous planning assumptions about `day_alignment_v1`, `overlapping_work` invalidating scores, pending core APIs, and TUI old-daemon capability handling are superseded. Core implements `day_alignment_v2`, unioned overlap with `overlap_counted_once`, direct protocol-2.0 calls, and three separate summary gauges. These updates change the Mac plan only; product implementation remains unapproved and untouched.
