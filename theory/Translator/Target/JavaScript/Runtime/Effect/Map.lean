/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad

/-!
# Map

The module defines how the runtime Effect writes the computation that gives the value of a function
at the value of a computation, {name}`Functor.map`: {lit}`Effect.map` of the computation and the
function.

## Implementation Notes

{lit}`Effect.map` takes the computation first and the function second, the order of a pipe of
Effect, where Lean takes the function first, so the template swaps the two arguments. The rule is an
assumption about Effect, which its vectors check where the computation gives its value and where it
fails.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- The computation that gives the value of a function at the value of a computation,
{lit}`Effect.map` of the computation and the function. -/
def Monad.map : Implementation where
  template := .call (.symbol (.effect "Effect" "map")) [.argument 1, .argument 0]
  trust := .assumption "`Effect.map(e, f)` gives `f` of the value that `e` gives, and fails where \
    `e` fails"

end Translator.Target.JavaScript.Effect
