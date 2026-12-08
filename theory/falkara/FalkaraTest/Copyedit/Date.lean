module

public import Falkara.Copyedit.Date

import all Std.Time.Date.Unit.Month
import all Std.Time.Date.Unit.Year

/-!
# Date

The module defines the checks of the dates and the times of day against the examples that rule
L-ORT-6 of the copyediting rules gives, every example that the rule fits and every example that it
misses.

## Implementation Notes

The checks are proved by {tactic}`decide +kernel`, as {tactic}`native_decide` proves every statement
by an axiom of its own.

The checks import the length of a month and the leap years with their definitions, which the kernel
of Lean unfolds.
-/

public section

namespace Falkara.Copyedit

/-- The date {lit}`2026-11-05` that the rule fits is a date. -/
theorem isDateOrTime_calendarDate : isDateOrTime "2026-11-05" = true := by
  decide +kernel

/-- The time of day {lit}`15:30Z` that the rule fits is a time of day. -/
theorem isDateOrTime_utcTimeOfDay : isDateOrTime "15:30Z" = true := by
  decide +kernel

/-- The time of day {lit}`00:00Z` that the rule fits is a time of day. -/
theorem isDateOrTime_beginningOfDay : isDateOrTime "00:00Z" = true := by
  decide +kernel

/-- The date and time of day {lit}`2026-11-05T15:30Z` that the rule fits is a date and a time of
day. -/
theorem isDateOrTime_dateAndTime : isDateOrTime "2026-11-05T15:30Z" = true := by
  decide +kernel

/-- The local time of day {lit}`16:30+01:00` that the rule fits in a how-to guide is a time of day
in a step. -/
theorem isDateOrTimeInStep_localTimeOfDay : isDateOrTimeInStep "16:30+01:00" = true := by
  decide +kernel

/-- The local time of day {lit}`16:30+01:00` that the rule misses outside a tutorial or a how-to
guide is no time of day there. -/
theorem isDateOrTime_localTimeOfDay : isDateOrTime "16:30+01:00" = false := by
  decide +kernel

/-- The date {lit}`November 5, 2026` that the rule misses is no date. -/
theorem isDateOrTime_monthName : isDateOrTime "November 5, 2026" = false := by
  decide +kernel

/-- The date {lit}`11/05/2026` that the rule misses is no date. -/
theorem isDateOrTime_slashes : isDateOrTime "11/05/2026" = false := by
  decide +kernel

/-- The time of day {lit}`3:30 p.m.` that the rule misses is no time of day. -/
theorem isDateOrTime_twelveHourClock : isDateOrTime "3:30 p.m." = false := by
  decide +kernel

/-- The time of day {lit}`15:30 CET` that the rule misses is no time of day. -/
theorem isDateOrTime_zoneAbbreviation : isDateOrTime "15:30 CET" = false := by
  decide +kernel

/-- February 29 of the leap year 2024 is a date. -/
theorem isDateOrTime_leapDay : isDateOrTime "2024-02-29" = true := by
  decide +kernel

/-- February 29 of the common year 2023 is no date. -/
theorem isDateOrTime_commonYear : isDateOrTime "2023-02-29" = false := by
  decide +kernel

/-- February 29 of the century year 1900, which is no leap year, is no date. -/
theorem isDateOrTime_centuryYear : isDateOrTime "1900-02-29" = false := by
  decide +kernel

end Falkara.Copyedit
