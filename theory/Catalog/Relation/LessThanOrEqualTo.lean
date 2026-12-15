/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Less Than or Equal To

The module defines the item Less than or equal to of the catalog.
-/

public section

namespace Catalog.Relation

/-- Whether the first rational number is less than or equal to the second.

{name}`LE.le` -/
abbrev lessThanOrEqualTo (first second : Rat) : Bool := decide (first ≤ second)

end Catalog.Relation
