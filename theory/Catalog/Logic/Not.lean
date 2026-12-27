/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Order.BooleanAlgebra.Defs

/-!
# Not

The module defines the item Not of the catalog.
-/

public section

namespace Catalog.Logic

/-- Whether a boolean does not hold, its negation.

{name}`Compl.compl` -/
abbrev not (value : Bool) : Bool := valueᶜ

end Catalog.Logic
