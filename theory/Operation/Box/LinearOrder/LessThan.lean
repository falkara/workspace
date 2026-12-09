/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Operation.Notion.Init.Prelude

/-!
# Less Than

The module defines the box Less than.
-/

public section

namespace Operation.Box.LinearOrder

/-- Whether the first rational number is less than the second.

{name}`LT.lt` -/
abbrev lessThan (first second : Rat) : Bool :=
  Operation.Notion.Decidable.decide (Operation.Notion.LessThan.lessThan first second)

/-- One is less than two. -/
theorem one_lessThan_two : lessThan 1 2 = true := by decide +kernel

/-- One is not less than one. -/
theorem one_lessThan_one : lessThan 1 1 = false := by decide +kernel

end Operation.Box.LinearOrder
