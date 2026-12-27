/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Divide

The module defines the item Divide of the catalog.
-/

public section

namespace Catalog.Arithmetic

/-- The quotient of two rational numbers, which is 0 where the divisor is 0.

{name}`HDiv.hDiv` -/
abbrev divide (first second : Rat) : Rat := first / second

end Catalog.Arithmetic
