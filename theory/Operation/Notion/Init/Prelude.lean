/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Init  -- shake: keep

/-!
# Prelude

The module defines the notions of {lit}`Init.Prelude` that the boxes build on.
-/

public section

namespace Operation.Notion

/-- The lesser of two values.

{name}`Min.min` -/
abbrev Minimum.minimum := @_root_.Min.min

/-- The greater of two values.

{name}`Max.max` -/
abbrev Maximum.maximum := @_root_.Max.max

/-- The conditional function, the first of two values where a boolean holds and the second where it
does not.

{name}`cond` -/
abbrev conditional := @_root_.cond

end Operation.Notion
