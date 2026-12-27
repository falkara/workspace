/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Misnamed

The module defines an item of the sample catalog that takes another name than its module.
-/

public section

namespace Fixture.Catalog

/-- A text.

{name}`String` -/
abbrev Text := String

end Fixture.Catalog
