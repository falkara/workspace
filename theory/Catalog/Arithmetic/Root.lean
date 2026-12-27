/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Mathlib.Mathlib.Data.Rat.NthRoot.Defs

/-!
# Root

The module defines the item Root of the catalog.
-/

public section

namespace Catalog.Arithmetic

/-- The root of a rational number of a degree, rounded down to a number of decimal places, which is
0 where the number is negative or the degree is not positive.

{name}`Rat.nthRoot` -/
abbrev root (value : Rat) (degree places : Int) : Rat := Rat.nthRoot degree places value

end Catalog.Arithmetic
