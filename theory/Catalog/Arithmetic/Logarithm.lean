/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.Int.Log
public import Mathlib.Data.Rat.Floor

/-!
# Logarithm

The module defines the item Logarithm of the catalog.
-/

public section

namespace Catalog.Arithmetic

/-- The logarithm of a rational number to an integer base, rounded down to an integer, which is 0
where the number is not positive or the base is less than 2.

{name}`Int.log` -/
abbrev logarithm (base : Int) (value : Rat) : Int := Int.log base.toNat value

end Catalog.Arithmetic
