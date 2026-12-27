/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Or

The module defines the item Or of the catalog.
-/

public section

namespace Catalog.Logic

/-- Whether either boolean holds, their disjunction.

{name}`Max.max` -/
abbrev or (first second : Bool) : Bool := max first second

end Catalog.Logic
