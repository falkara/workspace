/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Modulo

The module defines the item Modulo of the catalog.
-/

public section

namespace Catalog.Arithmetic

/-- The remainder of the division of two integers, at least 0 and less than the absolute value of
the divisor, and the dividend where the divisor is 0.

{name}`HMod.hMod` -/
abbrev modulo (first second : Int) : Int := first % second

end Catalog.Arithmetic
