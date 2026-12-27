/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Add

The module defines the item Add of the catalog.
-/

public section

namespace Catalog.Arithmetic

/-- The sum of two rational numbers.

{name}`HAdd.hAdd` -/
abbrev add (first second : Rat) : Rat := first + second

end Catalog.Arithmetic
