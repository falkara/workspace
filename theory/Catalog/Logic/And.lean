/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# And

The module defines the item And of the catalog.
-/

public section

namespace Catalog.Logic

/-- Whether both booleans hold, their conjunction.

{name}`Min.min` -/
abbrev and (first second : Bool) : Bool := min first second

end Catalog.Logic
