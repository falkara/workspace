/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Plain.Computation

/-!
# Map

The module defines how the runtime of plain objects writes the computation that gives the value of a
function at the value of a computation, {name}`Functor.map`: the function of the environment that
runs the computation and gives the object of the success of the function at its value, or its
failure.

## Implementation Notes

The certificate proves the rule from the model of JavaScript under the hypothesis of the runtime of
plain objects.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The computation that gives the value of a function at the value of a computation, and fails
where the computation fails. -/
def monadMap : Expression :=
  computationOf ["f", "computation"] (onSuccessOf "computation" "result"
    (successOf (.call (.identifier "f") [.member (.identifier "result") "value"])))

/-- The computation that gives the value of a function at the value of a computation, the call of
{name}`monadMap` at the function and the computation. -/
def Monad.map : Implementation where
  template := .call (.closed monadMap) [.argument 0, .argument 1]
  trust := .assumption "`map(f, c)` gives the success of `f` of the value of `c`, and the failure \
    of `c` where `c` fails"

end Translator.Target.JavaScript.Plain
