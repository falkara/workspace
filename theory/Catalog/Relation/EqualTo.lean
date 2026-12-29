/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Equal To

The module defines the item Equal to of the catalog.
-/

public section

namespace Catalog.Relation

/-- Whether the first rational number is equal to the second.

{name}`Eq` -/
abbrev equalTo (first second : Rat) : Bool := decide (first = second)

end Catalog.Relation
