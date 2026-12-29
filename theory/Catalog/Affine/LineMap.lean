/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.Ring.Rat
public import Mathlib.LinearAlgebra.AffineSpace.AffineMap

/-!
# LineMap

The module defines the item LineMap of the catalog.
-/

public section

namespace Catalog.Affine

/-- The point at a ratio of the way from a first rational number to a second, which is the first at
the ratio 0 and the second at the ratio 1.

{name}`AffineMap.lineMap` -/
abbrev lineMap (first second ratio : Rat) : Rat :=
  (AffineMap.lineMap first second : Rat →ᵃ[Rat] Rat) ratio

end Catalog.Affine
