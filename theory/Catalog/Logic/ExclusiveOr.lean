/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Order.SymmDiff

/-!
# Exclusive Or

The module defines the item Exclusive or of the catalog.
-/

public section

namespace Catalog.Logic

/-- Whether exactly one of the booleans holds, their exclusive or.

{name}`symmDiff` -/
abbrev exclusiveOr (first second : Bool) : Bool := symmDiff first second

end Catalog.Logic
