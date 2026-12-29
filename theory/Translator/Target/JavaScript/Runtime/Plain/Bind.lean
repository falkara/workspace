/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Plain.Computation

/-!
# Bind

The module defines how the runtime of plain objects writes the computation that runs a computation
and then the computation that a function gives at its value, {name}`Bind.bind`: the function of the
environment that runs the computation and then the computation of the function at its value in the
same environment, or gives the first failure.

## Implementation Notes

The certificate proves the rule from the model of JavaScript under the hypothesis of the runtime of
plain objects.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The computation that runs a computation and then the computation that a function gives at its
value, and fails with the first failure. -/
def monadBind : Expression :=
  computationOf ["computation", "f"] (onSuccessOf "computation" "result"
    (.call (.call (.identifier "f") [.member (.identifier "result") "value"])
      [.identifier "environment"]))

/-- The computation that runs a computation and then the computation that a function gives at its
value, the call of {name}`monadBind` at the computation and the function. -/
def Monad.bind : Implementation where
  template := .call (.closed monadBind) [.argument 0, .argument 1]
  trust := .assumption "`bind(c, f)` runs `c` and then `f` of its value, and gives the first \
    failure"

end Translator.Target.JavaScript.Plain
