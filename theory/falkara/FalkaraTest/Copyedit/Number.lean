module

public import Falkara.Copyedit.Number

/-!
# Number

The module defines the checks of the numbers against the examples that rule L-ORT-4 of the
copyediting rules gives, every example that the rule fits and every example that it misses but those
of the space before a unit, which the module of the numbers leaves out.

## Implementation Notes

The checks are proved by {tactic}`decide +kernel`, as {tactic}`native_decide` proves every statement
by an axiom of its own.
-/

public section

namespace Falkara.Copyedit

/-- The value {lit}`9.81 m/s²` that the rule fits formats its number. -/
theorem hasFormattedNumbers_acceleration : hasFormattedNumbers "9.81 m/s²" = true := by
  decide +kernel

/-- The value {lit}`60 Hz` that the rule fits formats its number. -/
theorem hasFormattedNumbers_frequency : hasFormattedNumbers "60 Hz" = true := by
  decide +kernel

/-- The value {lit}`50 %` that the rule fits formats its number. -/
theorem hasFormattedNumbers_percent : hasFormattedNumbers "50 %" = true := by
  decide +kernel

/-- The number one million in groups separated by thin spaces, which the rule fits, is formatted. -/
theorem hasFormattedNumbers_million : hasFormattedNumbers "1\u2009000\u2009000" = true := by
  decide +kernel

/-- The number {lit}`1000` that the rule fits is formatted. -/
theorem hasFormattedNumbers_thousand : hasFormattedNumbers "1000" = true := by
  decide +kernel

/-- The value {lit}`50%` that the rule misses is unformatted. -/
theorem hasFormattedNumbers_unspacedPercent : hasFormattedNumbers "50%" = false := by
  decide +kernel

/-- The number {lit}`1,000,000` that the rule misses is unformatted. -/
theorem hasFormattedNumbers_commas : hasFormattedNumbers "1,000,000" = false := by
  decide +kernel

/-- The number one million without groups is unformatted. -/
theorem hasFormattedNumbers_ungrouped : hasFormattedNumbers "1000000" = false := by
  decide +kernel

/-- The number one thousand in two groups is unformatted, as the SI Brochure isolates no single
digit. -/
theorem hasFormattedNumbers_groupedThousand : hasFormattedNumbers "1\u2009000" = false := by
  decide +kernel

/-- A fractional part of five digits in groups from the decimal marker is formatted. -/
theorem hasFormattedNumbers_fractionalPart : hasFormattedNumbers "3.141\u200959" = true := by
  decide +kernel

/-- A decimal comma is unformatted. -/
theorem hasFormattedNumbers_decimalComma : hasFormattedNumbers "2,5" = false := by
  decide +kernel

/-- A list of numbers separated by commas formats its numbers. -/
theorem hasFormattedNumbers_list : hasFormattedNumbers "A, B, and C cost 3, 4, and 5." = true := by
  decide +kernel

end Falkara.Copyedit
