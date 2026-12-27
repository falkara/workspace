/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Order.BooleanAlgebra.Defs

/-!
# Implies

The module defines the item Implies of the catalog.
-/

public section

namespace Catalog.Logic

/-- Whether the first boolean implies the second, their material implication.

{name}`HImp.himp` -/
abbrev implies (first second : Bool) : Bool := first ⇨ second

end Catalog.Logic
