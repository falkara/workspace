/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.Order.Ring.Unbundled.Rat

/-!
# Compare

The module defines the item Compare of the catalog.
-/

public section

namespace Catalog.Order

/-- The ordering of two rational numbers, whether the first is less than, equal to, or greater than
the second.

{name}`Ord.compare` -/
abbrev compare (first second : Rat) : Ordering := Ord.compare first second

end Catalog.Order
