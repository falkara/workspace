/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad

/-!
# Map2

The module defines how the runtime Effect writes the computation that runs two computations one
after the other and gives the value of a function at their values, {lit}`Applicative.map₂`:
{lit}`Effect.zipWith` of the two computations and the function.

## Implementation Notes

{lit}`Effect.zipWith` takes the two computations first and a function of both values at once, as
{lit}`Option.zipWith` does, so the template merges it from the function of the theory, a function
that gives a function. The rule is an assumption about Effect, which its vectors check where the
computations give their values and where they fail.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- The computation that runs two computations one after the other and gives the value of a
function at their values, {lit}`Effect.zipWith` of the two computations and the function of both
values. -/
def Monad.map₂ : Implementation where
  template := .call (.symbol (.effect "Effect" "zipWith")) [.argument 1, .argument 2, .uncurried 0]
  trust := .assumption "`Effect.zipWith(a, b, f)` runs `a` and then `b`, gives `f` of their \
    values, and fails with the first failure"

end Translator.Target.JavaScript.Effect
