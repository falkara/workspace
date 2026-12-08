/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Order.BooleanAlgebra.Defs
public import Editor.Notion.Mathlib.Order.Notation

/-!
# Not

The module defines the box Not.
-/

public section

namespace Editor.Box.BooleanAlgebra

/-- Whether a boolean does not hold, its negation.

{name}`Compl.compl` -/
abbrev not (value : Bool) : Bool := Editor.Notion.Complement.complement value

/-- Not of true is false.

{name}`Bool.not_true` -/
theorem not_true : not true = false := rfl

/-- Not of false is true.

{name}`Bool.not_false` -/
theorem not_false : not false = true := rfl

end Editor.Box.BooleanAlgebra
