/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.Order.Ring.Unbundled.Rat
public import Mathlib.Algebra.Ring.Rat
public import Mathlib.LinearAlgebra.AffineSpace.AffineMap

import Mathlib.Analysis.Convex.Segment
import Mathlib.Data.Rat.Cast.Order

/-!
# Scaling

The module defines the transfer of a size from the scale of a study to an accepted scale, and the
value at a position between two points, each a position with a value. A table of more points takes
one interpolation for every two neighbors, which agree where they meet.
-/

@[expose] public section

namespace Falkara.Proportion

/-- Gives the size that stands to an accepted size as a size of a study stands to the reference of
the study, such as the length of a bone from the lengths that a study measured of it and of a
reference. The accepted size and the reference are not 0, as the result has no proportion to keep
otherwise. Euclid states the fourth proportional of three straight lines, which the definition
states of three rational numbers.

[{cite "joyce1998euclid"}[VI.12]](https://mathcs.clarku.edu/~djoyce/java/elements/bookVI/propVI12.html) -/
def transfer (accepted studyReference studyTarget : ℚ) : ℚ :=
  studyTarget * (accepted / studyReference)

/-- Gives the value at a position between a lower and an upper point, each a position with a value:
the lower value at the lower position and below, the upper value at the upper position and above,
and a value linear in the position between the two. The lower position is less than the upper
position. Where the two are equal, the result is the lower value at every position.

The value between the two positions is that of the line {name}`AffineMap.lineMap`. -/
def interpolate (lowerPosition lowerValue upperPosition upperValue position : ℚ) : ℚ :=
  let weight := max 0 (min 1 ((position - lowerPosition) / (upperPosition - lowerPosition)))
  (1 - weight) * lowerValue + weight * upperValue

/-- A transferred size stands to the accepted size as the size of the study stands to its reference,
$`t(a, r, s) / a = s / r`. -/
theorem transfer_div (accepted studyReference studyTarget : ℚ) (accepted_ne : accepted ≠ 0) :
    transfer accepted studyReference studyTarget / accepted = studyTarget / studyReference := by
  grind [transfer]

/-- The transfer of the reference of a study gives the accepted size, $`t(a, r, r) = a`. -/
theorem transfer_self (accepted studyReference : ℚ) (studyReference_ne : studyReference ≠ 0) :
    transfer accepted studyReference studyReference = accepted :=
  mul_div_cancel₀ accepted studyReference_ne

/-- The interpolation at the lower position and below is the lower value, $`f(p) = v₀`. -/
theorem interpolate_of_le_lower (lowerPosition lowerValue upperPosition upperValue position : ℚ)
    (lower_le_upper : lowerPosition ≤ upperPosition) (le_lower : position ≤ lowerPosition) :
    interpolate lowerPosition lowerValue upperPosition upperValue position = lowerValue := by
  have := div_nonpos_of_nonpos_of_nonneg (sub_nonpos.2 le_lower) (sub_nonneg.2 lower_le_upper)
  simp [interpolate, max_eq_left ((min_le_right _ _).trans this)]

/-- The interpolation at the upper position and above is the upper value, $`f(p) = v₁`. -/
theorem interpolate_of_upper_le (lowerPosition lowerValue upperPosition upperValue position : ℚ)
    (lower_lt_upper : lowerPosition < upperPosition) (upper_le : upperPosition ≤ position) :
    interpolate lowerPosition lowerValue upperPosition upperValue position = upperValue := by
  have := (one_le_div (sub_pos.2 lower_lt_upper)).2 (sub_le_sub_right upper_le lowerPosition)
  grind [interpolate]

/-- The interpolation at the lower position is the lower value, $`f(p₀) = v₀`. -/
theorem interpolate_lower (lowerPosition lowerValue upperPosition upperValue : ℚ) :
    interpolate lowerPosition lowerValue upperPosition upperValue lowerPosition = lowerValue := by
  simp [interpolate]

/-- The interpolation at the upper position is the upper value, $`f(p₁) = v₁`. -/
theorem interpolate_upper (lowerPosition lowerValue upperPosition upperValue : ℚ)
    (lower_lt_upper : lowerPosition < upperPosition) :
    interpolate lowerPosition lowerValue upperPosition upperValue upperPosition = upperValue :=
  interpolate_of_upper_le _ _ _ _ _ lower_lt_upper le_rfl

/-- The interpolation between two points at one position is the lower value at every position,
$`f(p) = v₀`. -/
theorem interpolate_self (sharedPosition lowerValue upperValue position : ℚ) :
    interpolate sharedPosition lowerValue sharedPosition upperValue position = lowerValue := by
  simp [interpolate]

/-- The interpolation between the two positions is the line from the lower to the upper value,
$`f(p) = (1 - w) v₀ + w v₁` for $`w = (p - p₀) / (p₁ - p₀)`. -/
theorem interpolate_eq_lineMap (lowerPosition lowerValue upperPosition upperValue position : ℚ)
    (lower_lt_upper : lowerPosition < upperPosition) (lower_le : lowerPosition ≤ position)
    (le_upper : position ≤ upperPosition) :
    interpolate lowerPosition lowerValue upperPosition upperValue position =
      AffineMap.lineMap lowerValue upperValue
        ((position - lowerPosition) / (upperPosition - lowerPosition)) := by
  have := div_nonneg (sub_nonneg.2 lower_le) (sub_nonneg.2 lower_lt_upper.le)
  have := (div_le_one (sub_pos.2 lower_lt_upper)).2 (sub_le_sub_right le_upper lowerPosition)
  simp only [interpolate, AffineMap.lineMap_apply_ring, min_eq_right, max_eq_right, *]

/-- The interpolation lies between the two values, whichever is the greater,
$`min(v₀, v₁) ≤ f(p) ≤ max(v₀, v₁)`. -/
theorem interpolate_mem_uIcc (lowerPosition lowerValue upperPosition upperValue position : ℚ) :
    interpolate lowerPosition lowerValue upperPosition upperValue position ∈
      Set.uIcc lowerValue upperValue := by
  rw [← segment_eq_uIcc, segment_eq_image]
  exact ⟨_, ⟨le_max_left _ _, max_le zero_le_one (min_le_left _ _)⟩, rfl⟩

/-- The interpolations on either side of a point agree at the point, $`f(p₁) = g(p₁)`. -/
theorem interpolate_upper_eq_interpolate_lower (lowerPosition lowerValue sharedPosition sharedValue
    upperPosition upperValue : ℚ) (lower_lt_shared : lowerPosition < sharedPosition) :
    interpolate lowerPosition lowerValue sharedPosition sharedValue sharedPosition =
      interpolate sharedPosition sharedValue upperPosition upperValue sharedPosition := by
  rw [interpolate_upper _ _ _ _ lower_lt_shared, interpolate_lower]

end Falkara.Proportion
