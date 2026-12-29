/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Cases

The module defines the item Cases of the catalog.
-/

public section

namespace Catalog.Conditional

/-- The first of three rational numbers where an ordering is less than, the second where it is equal
to, and the third where it is greater than.

{name}`Ordering.casesOn` -/
abbrev cases (ordering : Ordering) (less equal greater : Rat) : Rat :=
  Ordering.casesOn ordering less equal greater

end Catalog.Conditional
