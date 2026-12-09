/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Operation.Notion.Init.Prelude

/-!
# Equal

The module defines the box Equal.
-/

public section

namespace Operation.Box.LinearOrder

/-- Whether two rational numbers are equal.

{name}`Eq` -/
abbrev equal (first second : Rat) : Bool :=
  Operation.Notion.Decidable.decide (Operation.Notion.Equality first second)

/-- One equals one. -/
theorem one_equal_one : equal 1 1 = true := by decide +kernel

/-- One does not equal two. -/
theorem one_equal_two : equal 1 2 = false := by decide +kernel

end Operation.Box.LinearOrder
