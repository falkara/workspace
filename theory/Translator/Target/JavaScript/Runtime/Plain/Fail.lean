/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Plain.Computation

/-!
# Fail

The module defines how the runtime of plain objects writes the computation that fails with an error,
{name}`MonadExcept.throw`: the function of the environment that gives the object of the failure of
the error.

## Implementation Notes

The certificate proves the rule from the model of JavaScript under the hypothesis of the runtime of
plain objects.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The computation that fails with an error. -/
def computationFail : Expression :=
  computationOf ["error"] (failureOf (.identifier "error"))

/-- The computation that fails with an error, the call of {name}`computationFail` at the error. -/
def Monad.fail : Implementation where
  template := .call (.closed computationFail) [.argument 0]
  trust := .assumption "`fail(e)` is the function of the environment that gives the object of the \
    failure of `e`"

end Translator.Target.JavaScript.Plain
