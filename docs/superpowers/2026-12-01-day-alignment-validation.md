# macOS Day Alignment validation

Implemented on `feat/day-alignment` from `73239da`, against core `63bbd82b` and the 2026-11-30 handoff. The app requires protocol 2.0 and consumes `day_alignment_v2` directly. Beta.9/build 27 and the shared preference storage keys are unchanged.

## Automated evidence

The final unit run passed all 553 tests using:

```sh
xcodebuild -project crona.xcodeproj -scheme crona -configuration Debug \
  -derivedDataPath /private/tmp/crona-macos-alignment-dd CODE_SIGNING_ALLOWED=NO \
  test -destination 'platform=macOS' -only-testing:cronaTests
```

Log: `/private/tmp/crona-alignment-final-suite.log`. Focused regression tests first reproduced the review findings in `/private/tmp/crona-alignment-review-red.log` and `/private/tmp/crona-alignment-review-retry-red.log`.

Coverage includes nullable versus zero values, partial and incomplete work, overlap information, unknown statuses/reasons, summary rounding, chart gaps, independent endpoint failure/retry, settings read barriers across all request slots, publication-time settings changes, stale responses, active calendar cache protection, Review reopening, timezone/activation/deletion invalidation, strict reporting timestamps, protocol mismatch, and preservation of working-time colors and raw preferences. `git diff --check` passed. A standalone Debug build also passed (`/private/tmp/crona-alignment-final-build.log`).

## Runtime evidence

Read-only calls to the existing Dev daemon confirmed protocol 2.0 and decoded actual day and summary responses. Interactive validation used a separate daemon with `CRONA_HOME=/private/tmp/crona-alignment-qa-20261201` and synthetic sessions/issues; no test data was written to the user's live or Dev data.

The compiled Debug bundle was copied to `/private/tmp/CronaAlignmentQA.app`. Only its bundle identifier and runtime directory were changed, isolating preferences and daemon discovery. This deliberately replaces the plan's original Debug launch path to avoid connecting the QA UI to the user's Dev daemon. The app was selected by exact path throughout.

Observed in the Debug UI:

- Stats: assessed 81 with Plan 75% / Rhythm 88%, true zero, partial no-plan with Rhythm 100%, provisional no-work, and green Away replacement.
- Calendar: green assessed heat, red assessed zero, neutral unassessed days, green Away, and empty padding/future cells.
- Glance: week/month calendars, date-driven summary refresh and separate component gauges.
- Review: daemon period summaries, distinct component sample counts, true-zero point with missing-day gaps, and successful reload after leaving and reopening Review.
- External QA boundary change: the historical result refreshed to 88 with Plan 75% / Rhythm 100%. The boundary was restored afterward.

The isolated QA app and daemon were stopped after validation. The installed live app was not controlled.

## Review and limits

One independent whole-diff review found no critical defects. The final fix pass addressed its important findings: settings barriers and worker cleanup, Review lifecycle/invalidation, visible cache retention, timestamp validation, calendar error recovery, endpoint-specific Review retries, and conservative previous-summary rendering. It also corrected hover context, future/padding glyphs, and the recorded-work scalar display. A preliminary menu-bar subscription finding was withdrawn after the reviewer verified the existing deferred read.

Failure/race scenarios were verified with controlled fake-daemon unit tests rather than a network fault proxy. Full VoiceOver navigation, system Light/Dark/Increase Contrast/Reduce Motion combinations, and every synthetic incomplete/overlap scenario were not individually exercised in the real app. Presentation and palette tests cover their relevant data states; this is not a claim of exhaustive accessibility or appearance certification.
