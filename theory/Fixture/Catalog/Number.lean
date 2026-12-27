/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Number

The module defines an item of the sample catalog that keeps every rule of the catalog.
-/

public section

namespace Fixture.Catalog

/-- A natural number.

{name}`Nat` -/
abbrev Number := Nat

end Fixture.Catalog
