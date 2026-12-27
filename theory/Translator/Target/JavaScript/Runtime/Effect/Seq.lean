/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad

/-!
# Seq

The module defines how the runtime Effect writes the computation that runs a computation of a
function and then the computation that a thunk gives, and gives the value of the function at its
value, {name}`Seq.seq`: {lit}`Effect.zipWith` of the computation, the effect that the thunk
suspends, and the application of the one value to the other.

## Implementation Notes

A thunk of the one value of the type of one value lowers to an arrow function of no parameter,
which {lit}`Effect.suspend` takes as it is, so the computation of the thunk runs only after the
computation of the function, as Lean runs it. The rule is an assumption about Effect, which its
vectors check where both computations give their values, where both fail, and where the second alone
fails.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- The closed arrow function that applies a function to a value, the combination of the two values
of the sequential application. -/
def applicationOf : JavaScript.Expression :=
  .arrow [] [.mk (.identifier "f") none, .mk (.identifier "a") none] .inline none
    (.expression (.call (.identifier "f") [.identifier "a"]))

/-- The computation that runs a computation of a function and then the computation that a thunk
gives, and gives the value of the function at its value, {lit}`Effect.zipWith` of the computation,
the effect that the thunk suspends, and {name}`applicationOf`. -/
def Monad.seq : Implementation where
  template := .call (.symbol (.effect "Effect" "zipWith"))
    [.argument 0, .call (.symbol (.effect "Effect" "suspend")) [.argument 1], .closed applicationOf]
  trust := .assumption "`Effect.zipWith(e, Effect.suspend(t), (f, a) => f(a))` runs `e` and then \
    the effect that `t` gives, gives the value of the function of `e` at the value of the second, \
    and fails with the first failure"

end Translator.Target.JavaScript.Effect
