/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad

/-!
# MapConst

The module defines how the runtime Effect writes the computation that runs a computation and gives a
value in place of its value, {name}`Functor.mapConst`: {lit}`Effect.as` of the computation and the
value.

## Implementation Notes

{lit}`Effect.as` takes the computation first and the value second, the order of a pipe of Effect,
where Lean takes the value first, so the template swaps the two arguments. The rule is an assumption
about Effect, which its vectors check where the computation gives its value and where it fails.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- The computation that runs a computation and gives a value in place of its value,
{lit}`Effect.as` of the computation and the value. -/
def Monad.mapConst : Implementation where
  template := .call (.symbol (.effect "Effect" "as")) [.argument 1, .argument 0]
  trust := .assumption "`Effect.as(e, x)` gives `x` where `e` gives a value, and fails where `e` \
    fails"

end Translator.Target.JavaScript.Effect
