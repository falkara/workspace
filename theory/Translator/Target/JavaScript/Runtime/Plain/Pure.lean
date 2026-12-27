/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Plain.Computation

/-!
# Pure

The module defines how the runtime of plain objects writes the computation that gives a value,
{name}`Pure.pure`: the function of the environment that gives the object of the success of the
value.

## Implementation Notes

The certificate proves the rule from the model of JavaScript under the hypothesis of the runtime of
plain objects.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The computation that gives a value and never fails. -/
def monadPure : Expression :=
  computationOf ["value"] (successOf (.identifier "value"))

/-- The computation that gives a value, the call of {name}`monadPure` at the value. -/
def Monad.pure : Implementation where
  template := .call (.closed monadPure) [.argument 0]
  trust := .assumption "`pure(x)` is the function of the environment that gives the object of the \
    success of `x`"

end Translator.Target.JavaScript.Plain
