/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Successor

The module defines an item of the sample catalog that is a function, whose name opens with a small
letter, and keeps every rule of the catalog, with a theorem beside its definition.
-/

public section

namespace Fixture.Catalog

/-- The successor of a natural number.

{name}`Nat.succ` -/
abbrev successor (number : Nat) : Nat := Nat.succ number

/-- The successor of zero is one. -/
theorem successor_zero : successor 0 = 1 := rfl

end Fixture.Catalog
