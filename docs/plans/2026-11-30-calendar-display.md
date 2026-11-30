# Shared activity calendar settings

Use the daemon's calendarHeatmap and calendarMetric settings for both Stats and
Glance. The metric wire values are focus_score and working_time. Match the TUI
defaults: heatmap off, focus score selected. General > Calendar writes through
CoreSettingsService.patch; settings.changed refreshes the observed service.
Do not maintain a separate Mac preference or overwrite the daemon's values.

Worked Time uses workedSeconds only, excluding breaks. Use a fixed scale across months: progressive green from 0–8h,
blend to yellow at 16h, then to red at 24h. Clamp beyond 24h.
Keep selection, today outlines, future restrictions, Away markers, and scheduling
date pickers unchanged.

Validation: wire defaults/unknown values, writes through the fake daemon,
external settings.changed events, worked-time values and intensity, batch calendar
metrics when scores fail, full unit suite, and the Debug build.
