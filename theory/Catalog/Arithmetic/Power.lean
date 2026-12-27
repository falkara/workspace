/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Power

The module defines the item Power of the catalog.
-/

public section

namespace Catalog.Arithmetic

/-- The power of a rational number to an integer exponent, which is 1 where the exponent is 0, and 0
where the base is 0 and the exponent is negative.

{name}`HPow.hPow` -/
abbrev power (base : Rat) (exponent : Int) : Rat := base ^ exponent

end Catalog.Arithmetic
