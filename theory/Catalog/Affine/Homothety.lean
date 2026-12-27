/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.Ring.Rat
public import Mathlib.LinearAlgebra.AffineSpace.AffineMap

/-!
# Homothety

The module defines the item Homothety of the catalog.
-/

public section

namespace Catalog.Affine

/-- The image of a rational number by the homothety of a center and a ratio, which scales its
distance from the center by the ratio.

{name}`AffineMap.homothety` -/
abbrev homothety (center ratio point : Rat) : Rat :=
  (AffineMap.homothety center ratio : Rat →ᵃ[Rat] Rat) point

end Catalog.Affine
