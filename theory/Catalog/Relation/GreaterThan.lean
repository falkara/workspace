/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Greater Than

The module defines the item Greater than of the catalog.
-/

public section

namespace Catalog.Relation

/-- Whether the first rational number is greater than the second.

{name}`LT.lt` -/
abbrev greaterThan (first second : Rat) : Bool := decide (second < first)

end Catalog.Relation
