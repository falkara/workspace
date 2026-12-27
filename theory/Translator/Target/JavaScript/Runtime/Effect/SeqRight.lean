/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad

/-!
# SeqRight

The module defines how the runtime Effect writes the computation that runs a computation and then
the computation that a thunk gives, and gives the value of the second, {name}`SeqRight.seqRight`:
{lit}`Effect.zipWith` of the computation, the effect that the thunk suspends, and the function that
gives the second of two values.

## Implementation Notes

Effect 4 has no function of its own that keeps the second of two values of effects, so the template
takes the binary map of Effect, as the binary map of the theory does, with a closed function that
gives the second value. The rule is an assumption about Effect, which its vectors check where both
computations give their values, where both fail, and where the second alone fails.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- The closed arrow function that gives the second of two values, whose first parameter its name
marks as unused. -/
def secondOf : JavaScript.Expression :=
  .arrow [] [.mk (.identifier "_first") none, .mk (.identifier "second") none] .inline none
    (.expression (.identifier "second"))

/-- The computation that runs a computation and then the computation that a thunk gives, and gives
the value of the second, {lit}`Effect.zipWith` of the computation, the effect that the thunk
suspends, and {name}`secondOf`. -/
def Monad.seqRight : Implementation where
  template := .call (.symbol (.effect "Effect" "zipWith"))
    [.argument 0, .call (.symbol (.effect "Effect" "suspend")) [.argument 1], .closed secondOf]
  trust := .assumption "`Effect.zipWith(e, Effect.suspend(t), (_first, second) => second)` runs \
    `e` and then the effect that `t` gives, gives the value of the second, and fails with the \
    first failure"

end Translator.Target.JavaScript.Effect
