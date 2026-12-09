/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Editor.Notion.Init.Prelude

/-!
# Multiply

The module defines the box Multiply.
-/

public section

namespace Editor.Box.Field

/-- The product of two rational numbers, the multiplication of their field.

{name}`HMul.hMul` -/
abbrev multiply (first second : Rat) : Rat :=
  Editor.Notion.HeterogeneousMultiplication.heterogeneousMultiplication first second

/-- Two multiplied by three is six. -/
theorem two_multiply_three_eq_six : multiply 2 3 = 6 := by decide +kernel

end Editor.Box.Field
