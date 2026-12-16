/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Plain

/-!
# Runtime

The module defines the runtimes of the target JavaScript, the libraries that the expressions of a
program call beside the operators and the literals of JavaScript, and the rule by which each
runtime implements every primitive of the translator.

## Implementation Notes

The target is one, JavaScript, as every runtime writes the same syntax and runs in the same model,
so a runtime chooses the rules of the primitives alone, and every lowering, assumption, and status
takes the runtime as a parameter.
-/

@[expose] public section

namespace Translator.Target.JavaScript

/-- A runtime of the target JavaScript. -/
inductive Runtime where
  /-- The runtime of Effect. -/
  | effect
  /-- The runtime of plain objects, which needs no library. -/
  | plain
  deriving Repr, DecidableEq

/-- Gives the rule by which a runtime implements a primitive. -/
def Runtime.rule : Runtime → Core.Primitive → JavaScript.Realization
  | .effect => Effect.rule
  | .plain => Plain.rule

end Translator.Target.JavaScript
