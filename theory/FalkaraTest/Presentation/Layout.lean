module

public import Falkara.Presentation.Layout
public import Mathlib.Data.List.Pairwise

/-!
# Layout

The module defines the checks of the line lengths of the measure tokens: they are those of USWDS 3,
and they run from the shortest to the longest, each longer than the one before it.

## Implementation Notes

The checks are proved by {tactic}`decide +kernel`, as {tactic}`native_decide` proves every
statement by an axiom of its own.
-/

public section

namespace Falkara.Presentation

/-- The line lengths are those of the measure tokens of USWDS 3, 44, 60, 64, 68, 72, and 88 ex.

[{cite "uswds2024measure"}[Measure tokens]](https://designsystem.digital.gov/design-tokens/typesetting/measure/#measure-tokens) -/
theorem measures_eq : measures = [44, 60, 64, 68, 72, 88] := by
  decide +kernel

/-- The line lengths run from the shortest to the longest, each longer than the one before it.

[{cite "uswds2024measure"}[Measure tokens]](https://designsystem.digital.gov/design-tokens/typesetting/measure/#measure-tokens) -/
theorem measures_pairwise_lt : measures.Pairwise (· < ·) := by
  decide +kernel

end Falkara.Presentation
