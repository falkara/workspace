/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.Order.Ring.Unbundled.Rat
public import Mathlib.Order.Interval.Set.Defs

import Mathlib.Algebra.Order.Group.Abs
import Mathlib.Algebra.Order.Ring.Rat

/-!
# Tolerance

The module defines the conditions that a value lies between two bounds and that a value differs from
a target by at most a tolerance.

## Implementation Notes

A condition gives a boolean, as a caller decides by it, and a theorem states the proposition that it
decides.

The condition of a tolerance is that of the two bounds at the tolerance below and above the target,
so it takes no absolute value, which the theorem of the condition states instead.
-/

@[expose] public section

namespace Falkara.Proportion

/-- Tells whether a value lies between a lower and an upper bound, either bound included.

The condition is membership in the closed interval {name}`Set.Icc`. -/
def isWithin (value lower upper : ℚ) : Bool :=
  decide (lower ≤ value) && decide (value ≤ upper)

/-- Tells whether a value differs from a target by at most a tolerance. No value is within a
negative tolerance.

The condition bounds the absolute value {name}`abs` of the difference. -/
def isWithinTolerance (value target tolerance : ℚ) : Bool :=
  isWithin value (target - tolerance) (target + tolerance)

/-- A value is within two bounds exactly when it is at least the lower and at most the upper,
$`l ≤ v ≤ u`. -/
theorem isWithin_iff (value lower upper : ℚ) :
    isWithin value lower upper = true ↔ lower ≤ value ∧ value ≤ upper := by
  simp [isWithin]

/-- A value is within two bounds exactly when it lies in the closed interval between them,
$`v ∈ [l, u]`. -/
theorem isWithin_iff_mem_Icc (value lower upper : ℚ) :
    isWithin value lower upper = true ↔ value ∈ Set.Icc lower upper :=
  isWithin_iff value lower upper

/-- A value is within a tolerance of a target exactly when the absolute value of their difference is
at most the tolerance, $`|v - t| ≤ d`. -/
theorem isWithinTolerance_iff (value target tolerance : ℚ) :
    isWithinTolerance value target tolerance = true ↔ |value - target| ≤ tolerance := by
  rw [isWithinTolerance, isWithin_iff, abs_le, neg_le_sub_iff_le_add, sub_le_iff_le_add,
    sub_le_iff_le_add, add_comm target]

end Falkara.Proportion
