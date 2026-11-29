# Glance wellbeing summary

Show four half-circle gauges matching the TUI summary: Mood, Energy, Sleep,
and Screen left. Before a daily check-in, gauges show the selected day's
trailing seven-day averages. After check-in, show daily values and retain
seven-day averages below for comparison. Omitted daily values stay blank.
Use configured sleep targets and screen limits, and distinguish missing data
from zero. Keep the existing check-in editor.

Plan:
- Add tests for average/daily presentation, missing metrics, screen overages,
  trailing date ranges, and unavailable rollups.
- Add the metrics.rollup wire subset and a dedicated Glance wellbeing model,
  composed by CompanionAppState. Observe it directly in the pane.
- Render compact, accessible gauges and refresh averages after saving.
- Verify unit tests, build, and the exact Debug app's wellbeing pane.
