/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Minimum

The module defines the item Minimum of the catalog.
-/

public section

namespace Catalog.Order

/-- The lesser of two rational numbers, the minimum of their order.

{name}`Min.min` -/
abbrev minimum (first second : Rat) : Rat := min first second

end Catalog.Order
