/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Operation.Notion.Init.Prelude

/-!
# Maximum

The module defines the box Maximum.
-/

public section

namespace Operation.Box.LinearOrder

/-- The greater of two rational numbers, the maximum of their order.

{name}`Max.max` -/
abbrev maximum (first second : Rat) : Rat :=
  Operation.Notion.Maximum.maximum first second

/-- The maximum of one and two is two. -/
theorem maximum_one_two : maximum 1 2 = 2 := by decide +kernel

end Operation.Box.LinearOrder
