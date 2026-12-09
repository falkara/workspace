/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Operation.Notion.Init.Prelude

/-!
# Minimum

The module defines the box Minimum.
-/

public section

namespace Operation.Box.LinearOrder

/-- The lesser of two rational numbers, the minimum of their order.

{name}`Min.min` -/
abbrev minimum (first second : Rat) : Rat :=
  Operation.Notion.Minimum.minimum first second

/-- The minimum of one and two is one. -/
theorem minimum_one_two : minimum 1 2 = 1 := by decide +kernel

end Operation.Box.LinearOrder
