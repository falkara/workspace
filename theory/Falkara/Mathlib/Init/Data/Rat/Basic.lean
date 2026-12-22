/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Falkara.Linter

/-!
# Rational

The module defines the checked quotient of two rational numbers, which is none where the divisor
is 0, and otherwise the quotient, the number whose product with the divisor is the dividend.

## Implementation Notes

The module builds on the rational numbers of the core of Lean alone, so a module that imports it
brings no notation of Mathlib with it.
-/

@[expose] public section

namespace Rat

/-- The quotient of two rational numbers, and none where the divisor is 0. -/
@[nolint sourced] -- A candidate for a contribution to Mathlib.
def div? (dividend divisor : Rat) : Option Rat :=
  if divisor = 0 then none else some (dividend / divisor)

/-- A quotient is the number whose product with the divisor is the dividend, where the divisor is
not 0. -/
theorem div?_eq_some_iff {dividend divisor quotient : Rat} :
    div? dividend divisor = some quotient ↔ divisor ≠ 0 ∧ quotient * divisor = dividend := by
  grind [div?]

end Rat
