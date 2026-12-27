/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.Nat.NthRoot.Defs
import Falkara.Linter

/-!
# Root

The module defines the floor of the root of an integer, which Mathlib states for the natural
numbers alone.

## Implementation Notes

The module states it in the namespace {name}`Int`, as Mathlib would take it, by the natural number
of an integer, as {lit}`Int.sqrt` of Mathlib takes the floor of the square root: the root of the
natural number of an integer, which is 0 for an integer below 0.
-/

@[expose] public section

namespace Int

/-- The floor of the root of an integer of a degree, 0 for an integer below 0, and 1 at the degree
0.

{name}`Nat.nthRoot` -/
@[nolint sourced] -- A candidate for a contribution to Mathlib.
def nthRoot (n : Nat) (x : Int) : Int :=
  Nat.nthRoot n x.toNat

end Int
