/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# If

The module defines the item If of the catalog.
-/

public section

namespace Catalog.Conditional

/-- The first of two rational numbers where a condition holds, and the second where it does not.

{name}`cond` -/
abbrev «if» (condition : Bool) («then» «else» : Rat) : Rat := cond condition «then» «else»

end Catalog.Conditional
