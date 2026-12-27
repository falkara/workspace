/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Less Than

The module defines the item Less than of the catalog.
-/

public section

namespace Catalog.Relation

/-- Whether the first rational number is less than the second.

{name}`LT.lt` -/
abbrev lessThan (first second : Rat) : Bool := decide (first < second)

end Catalog.Relation
