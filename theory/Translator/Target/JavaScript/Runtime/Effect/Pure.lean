/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad

/-!
# Pure

The module defines how the runtime Effect writes the computation that gives a value,
{name}`Pure.pure`: the effect {lit}`Effect.succeed` of the value.

## Implementation Notes

The rule is an assumption about Effect, which its vectors check against the value that the kernel of
Lean computes.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- The computation that gives a value, {lit}`Effect.succeed` of the value. -/
def Monad.pure : Implementation where
  template := .call (.symbol (.effect "Effect" "succeed")) [.argument 0]
  trust := .assumption "`Effect.succeed(x)` gives `x` and never fails"

end Translator.Target.JavaScript.Effect
