/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Editor.Notion.Init.Prelude

/-!
# Less Than

The module defines the box Less than.
-/

public section

namespace Editor.Box.LinearOrder

/-- Whether the first rational number is less than the second.

{name}`LT.lt` -/
abbrev lessThan (first second : Rat) : Bool :=
  Editor.Notion.Decidable.decide (Editor.Notion.LessThan.lessThan first second)

/-- One is less than two. -/
theorem one_lessThan_two : lessThan 1 2 = true := by decide +kernel

/-- One is not less than one. -/
theorem one_lessThan_one : lessThan 1 1 = false := by decide +kernel

end Editor.Box.LinearOrder
