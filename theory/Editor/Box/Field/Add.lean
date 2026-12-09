/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Editor.Notion.Init.Prelude

/-!
# Add

The module defines the box Add.
-/

public section

namespace Editor.Box.Field

/-- The sum of two rational numbers, the addition of their field.

{name}`HAdd.hAdd` -/
abbrev add (first second : Rat) : Rat :=
  Editor.Notion.HeterogeneousAddition.heterogeneousAddition first second

/-- One added to one is two. -/
theorem one_add_one_eq_two : add 1 1 = 2 := by decide +kernel

end Editor.Box.Field
