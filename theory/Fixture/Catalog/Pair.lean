/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Fixture.Catalog.Number

/-!
# Pair

The module defines two items of the sample catalog in one module, which build on another item.
-/

public section

namespace Fixture.Catalog

/-- A pair of natural numbers.

{name}`Prod` -/
abbrev Pair := Prod Number Number

/-- A list of natural numbers.

{name}`List` -/
abbrev Numbers := List Number

end Fixture.Catalog
