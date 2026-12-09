/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Order.BooleanAlgebra.Defs
public import Operation.Notion.Mathlib.Order.Notation

/-!
# Not

The module defines the box Not.
-/

public section

namespace Operation.Box.BooleanAlgebra

/-- Whether a boolean does not hold, its negation.

{name}`Compl.compl` -/
abbrev not (value : Bool) : Bool := Operation.Notion.Complement.complement value

/-- Not of true is false.

{name}`Bool.not_true` -/
theorem not_true : not true = false := rfl

/-- Not of false is true.

{name}`Bool.not_false` -/
theorem not_false : not false = true := rfl

end Operation.Box.BooleanAlgebra
