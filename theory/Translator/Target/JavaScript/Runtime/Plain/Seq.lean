/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Plain.Computation

/-!
# Seq

The module defines how the runtime of plain objects writes the computation that runs a computation
of a function and then the computation that a thunk gives, and gives the value of the function at
its value, {name}`Seq.seq`: the function of the environment that runs the computation, calls the
thunk where it succeeds, runs the computation of the thunk, and gives the object of the success of
the function at its value, or the first failure.

## Implementation Notes

A thunk of the one value of the type of one value lowers to an arrow function of no parameter, so
the runtime calls it at no argument, and only after the computation of the function succeeds, as
Lean runs the second computation only then. The outcome of the computation of the function is
bound to {lit}`mapping`, as {lit}`function` is a word that JavaScript reserves.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The computation that runs a computation of a function and then the computation that a thunk
gives, and gives the value of the function at its value, and fails with the first failure. -/
def monadSeq : Expression :=
  computationOf ["computation", "thunk"] (onSuccessOf "computation" "mapping"
    (forcedOf "thunk" "second" (onSuccessOf "second" "argument"
      (successOf (.call (.member (.identifier "mapping") "value")
        [.member (.identifier "argument") "value"])))))

/-- The computation that runs a computation of a function and then the computation that a thunk
gives, the call of {name}`monadSeq` at the computation and the thunk. -/
def Monad.seq : Implementation where
  template := .call (.closed monadSeq) [.argument 0, .argument 1]
  trust := .assumption "`seq(c, t)` runs `c` and then the computation that `t` gives, gives the \
    success of the function of `c` at the value of the second, and gives the first failure"

end Translator.Target.JavaScript.Plain
