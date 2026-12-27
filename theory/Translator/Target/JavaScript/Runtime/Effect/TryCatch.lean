/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad

/-!
# TryCatch

The module defines how the runtime Effect writes the computation that runs a computation and, where
it fails, the computation that a handler gives at its error, {name}`MonadExcept.tryCatch`:
{lit}`Effect.catch` of the computation and the handler.

## Implementation Notes

{lit}`Effect.catch` handles every failure of the error channel and leaves a defect a defect, as Lean
handles the failures of the monad alone. The rule is an assumption about Effect, which its vectors
check where the computation fails, where it gives its value, and where the handler fails.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- The computation that runs a computation and, where it fails, the computation that a handler
gives at its error, {lit}`Effect.catch` of the computation and the handler. -/
def Monad.tryCatch : Implementation where
  template := .call (.symbol (.effect "Effect" "catch")) [.argument 0, .argument 1]
  trust := .assumption "`Effect.catch(e, h)` gives the value of `e` where it gives one, and runs \
    the effect that `h` gives at the error of `e` where `e` fails"

end Translator.Target.JavaScript.Effect
