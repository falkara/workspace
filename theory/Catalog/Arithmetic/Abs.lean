/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.Order.Ring.Unbundled.Rat

/-!
# Abs

The module defines the item Abs of the catalog.
-/

public section

namespace Catalog.Arithmetic

/-- The absolute value of a rational number.

{name (full := _root_.abs)}`abs` -/
abbrev abs (value : Rat) : Rat := |value|

end Catalog.Arithmetic
