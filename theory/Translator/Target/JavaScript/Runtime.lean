/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Effect
public import Translator.Target.JavaScript.Runtime.Plain

/-!
# Runtime

The module defines the runtimes of the target JavaScript, the libraries that the expressions of a
program call beside the operators and the literals of JavaScript, the realization of the monad of
the computations and of the types by each runtime, the word that names a function at that monad,
whether a pipe applies its functions, and the rule by which it implements every primitive of the
translator.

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

/-- Gives the realization of the monad of the computations by a runtime, which every runtime has, as
every runtime writes computations. -/
def Runtime.monad : Runtime → MonadRealization
  | .effect => Effect.monad
  | .plain => Plain.monad

/-- Gives the realization of the types by a runtime. -/
def Runtime.types : Runtime → TypeRealization
  | .effect => Effect.types
  | .plain => Plain.types

/-- Gives the word that names a function and a constructor at the monad of the computations in a
runtime, after the words of the function, as Effect names the functions of its effects, such as
{lit}`behaviorEffect`. -/
def Runtime.computationWord : Runtime → String
  | .effect => "Effect"
  | .plain => "Computation"

/-- Tells whether a pipe applies the functions of a runtime, as {lit}`pipe` of Effect does, so that a
function takes a second signature without one of its parameters, while a function of any other
runtime takes every argument in one call. -/
def Runtime.pipes : Runtime → Bool
  | .effect => true
  | .plain => false

/-- Gives the rule by which a runtime implements a primitive. -/
def Runtime.rule : Runtime → Core.Primitive → JavaScript.Realization
  | .effect => Effect.rule
  | .plain => Plain.rule

end Translator.Target.JavaScript
