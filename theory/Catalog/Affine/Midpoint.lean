/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.CharP.Invertible
public import Mathlib.Algebra.Field.Rat
public import Mathlib.LinearAlgebra.AffineSpace.Midpoint

/-!
# Midpoint

The module defines the item Midpoint of the catalog.
-/

public section

namespace Catalog.Affine

/-- The midpoint of two rational numbers.

{name (full := _root_.midpoint)}`midpoint` -/
abbrev midpoint (first second : Rat) : Rat := _root_.midpoint Rat first second

end Catalog.Affine
