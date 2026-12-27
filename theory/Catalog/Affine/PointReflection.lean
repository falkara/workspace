/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.Torsor.Defs
public import Mathlib.Data.Rat.Defs

/-!
# PointReflection

The module defines the item PointReflection of the catalog.
-/

public section

namespace Catalog.Affine

/-- The reflection of a rational number in a center, which lies as far from the center on its other
side.

{name}`Equiv.pointReflection` -/
abbrev pointReflection (center point : Rat) : Rat := Equiv.pointReflection center point

end Catalog.Affine
