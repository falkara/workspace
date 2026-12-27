/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Order.BooleanAlgebra.Defs

/-!
# Difference

The module defines the item Difference of the catalog.
-/

public section

namespace Catalog.Logic

/-- Whether the first boolean holds and the second does not, their difference.

{name}`SDiff.sdiff` -/
abbrev difference (first second : Bool) : Bool := first \ second

end Catalog.Logic
