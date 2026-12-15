/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Multiply

The module defines the item Multiply of the catalog.
-/

public section

namespace Catalog.Arithmetic

/-- The product of two rational numbers.

{name}`HMul.hMul` -/
abbrev multiply (first second : Rat) : Rat := first * second

end Catalog.Arithmetic
