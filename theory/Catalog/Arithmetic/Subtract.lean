/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Subtract

The module defines the item Subtract of the catalog.
-/

public section

namespace Catalog.Arithmetic

/-- The difference of two rational numbers.

{name}`HSub.hSub` -/
abbrev subtract (first second : Rat) : Rat := first - second

end Catalog.Arithmetic
