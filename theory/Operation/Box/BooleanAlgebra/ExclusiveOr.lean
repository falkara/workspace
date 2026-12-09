/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Operation.Notion.Mathlib.Order.SymmDiff

/-!
# Exclusive Or

The module defines the box Exclusive or.
-/

public section

namespace Operation.Box.BooleanAlgebra

/-- Whether exactly one of the booleans holds, their exclusive or.

{name}`symmDiff` -/
abbrev exclusiveOr (first second : Bool) : Bool :=
  Operation.Notion.symmetricDifference first second

/-- False exclusive or a boolean is the boolean.

{name}`Bool.false_xor` -/
theorem false_exclusiveOr (second : Bool) : exclusiveOr false second = second := by
  cases second <;> rfl

/-- True exclusive or a boolean is the negation of the boolean.

{name}`Bool.true_xor` -/
theorem true_exclusiveOr (second : Bool) : exclusiveOr true second = !second := by
  cases second <;> rfl

end Operation.Box.BooleanAlgebra
