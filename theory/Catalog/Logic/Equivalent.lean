/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Order.SymmDiff

/-!
# Equivalent

The module defines the item Equivalent of the catalog.
-/

public section

namespace Catalog.Logic

/-- Whether the booleans both hold or neither does, their equivalence.

{name}`bihimp` -/
abbrev equivalent (first second : Bool) : Bool := bihimp first second

end Catalog.Logic
