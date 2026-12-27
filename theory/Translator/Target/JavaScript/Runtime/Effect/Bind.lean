/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad

/-!
# Bind

The module defines how the runtime Effect writes the computation that runs a computation and then
the computation that a function gives at its value, {name}`Bind.bind`: {lit}`Effect.flatMap` of the
computation and the function.

## Implementation Notes

The rule is an assumption about Effect, which its vectors check where the computation gives its
value and where it fails.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- The computation that runs a computation and then the computation that a function gives at its
value, {lit}`Effect.flatMap` of the computation and the function. -/
def Monad.bind : Implementation where
  template := .call (.symbol (.effect "Effect" "flatMap")) [.argument 0, .argument 1]
  trust := .assumption "`Effect.flatMap(e, f)` runs `e` and then `f` of the value that `e` \
    gives, and fails with the first failure"

end Translator.Target.JavaScript.Effect
