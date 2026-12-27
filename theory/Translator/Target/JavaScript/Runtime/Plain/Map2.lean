/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Plain.Computation

/-!
# Map2

The module defines how the runtime of plain objects writes the computation that runs two
computations one after the other and gives the value of a function at their values,
{lit}`Applicative.map₂`: the function of the environment that runs the first computation and then
the second and gives the object of the success of the function at their values, or the first
failure.

## Implementation Notes

A function of the theory that takes two parameters is a function that gives a function, so the
binary map calls it at one value and then at the other, as a function of the plain runtime is never
the function of both parameters at once that {lit}`Effect.zipWith` takes. The certificate proves
the rule from the model of JavaScript under the hypothesis of the runtime of plain objects.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The computation that runs two computations one after the other and gives the value of a
function at their values, and fails with the first failure. -/
def monadMap₂ : Expression :=
  computationOf ["f", "first", "second"] (onSuccessOf "first" "left" (onSuccessOf "second" "right"
    (successOf (.call (.call (.identifier "f") [.member (.identifier "left") "value"])
      [.member (.identifier "right") "value"]))))

/-- The computation that runs two computations one after the other and gives the value of a
function at their values, the call of {name}`monadMap₂` at the function and the two
computations. -/
def Monad.map₂ : Implementation where
  template := .call (.closed monadMap₂) [.argument 0, .argument 1, .argument 2]
  trust := .assumption "`map₂(f, a, b)` runs `a` and then `b`, gives the success of `f` of their \
    values, and gives the first failure"

end Translator.Target.JavaScript.Plain
