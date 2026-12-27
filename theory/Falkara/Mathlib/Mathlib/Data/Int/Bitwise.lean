/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.Nat.Bits
import Falkara.Linter

/-!
# Bitwise

The module defines the number of the bits of an integer, which Mathlib states for the natural
numbers alone.

## Implementation Notes

The module states it in the namespace {name}`Int`, as Mathlib would take it, by the natural number
of an integer, as {lit}`Int.sqrt` of Mathlib takes the floor of the square root: the number of the
bits of the absolute value.
-/

@[expose] public section

namespace Int

/-- The number of the bits of the absolute value of an integer, and 0 for 0.

{name}`Nat.size` -/
@[nolint sourced] -- A candidate for a contribution to Mathlib.
def size (x : Int) : Nat :=
  x.natAbs.size

end Int
