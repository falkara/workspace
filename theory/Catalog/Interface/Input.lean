/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Input

The module defines the item Input of the catalog.
-/

public section

namespace Catalog.Interface

universe u

/-- An input of the diagram, which gives at every step the value that the diagram takes.

{name}`id` -/
abbrev input {Value : Type u} (signal : Value) : Value := id signal

end Catalog.Interface
