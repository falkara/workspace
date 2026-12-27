/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad

/-!
# Fail

The module defines how the runtime Effect writes the computation that fails with an error,
{name}`MonadExcept.throw`: the effect {lit}`Effect.fail` of the error.

## Implementation Notes

The rule is an assumption about Effect, which its vectors check against the failure that the kernel
of Lean computes.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- The computation that fails with an error, {lit}`Effect.fail` of the error. -/
def Monad.fail : Implementation where
  template := .call (.symbol (.effect "Effect" "fail")) [.argument 0]
  trust := .assumption "`Effect.fail(x)` fails with `x`"

end Translator.Target.JavaScript.Effect
