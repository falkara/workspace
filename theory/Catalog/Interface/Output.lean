/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Output

The module defines the item Output of the catalog.
-/

public section

namespace Catalog.Interface

universe u

/-- An output of the diagram, which gives at every step the value that its signal carries.

{name}`id` -/
abbrev output {Value : Type u} (signal : Value) : Value := id signal

end Catalog.Interface
