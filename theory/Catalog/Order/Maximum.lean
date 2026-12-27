/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Maximum

The module defines the item Maximum of the catalog.
-/

public section

namespace Catalog.Order

/-- The greater of two rational numbers, the maximum of their order.

{name}`Max.max` -/
abbrev maximum (first second : Rat) : Rat := max first second

end Catalog.Order
