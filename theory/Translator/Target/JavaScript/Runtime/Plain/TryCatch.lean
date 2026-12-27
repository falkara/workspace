/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Plain.Computation

/-!
# TryCatch

The module defines how the runtime of plain objects writes the computation that runs a computation
and, where it fails, the computation that a handler gives at its error,
{name}`MonadExcept.tryCatch`: the function of the environment that runs the computation and gives
its outcome where it succeeds,
and the outcome of the computation that the handler gives at the error in the same environment
where it fails.

## Implementation Notes

The outcome of the computation is read twice, for its tag and for its error, so it is the parameter
of an arrow function that the body calls at once, as
{name}`Translator.Target.JavaScript.Plain.onSuccessOf` binds it.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The computation that runs a computation and, where it fails, the computation that a handler
gives at its error. -/
def computationTryCatch : Expression :=
  computationOf ["computation", "handler"]
    (.call
      (.parenthesized (.arrow [] [parameterOf "outcome"] .inline none (.expression
        (.conditional
          (.binary .strictEquals (.member (.identifier "outcome") "_tag")
            (.literal (.string "Failure")))
          (.call (.call (.identifier "handler") [.member (.identifier "outcome") "error"])
            [.identifier "environment"])
          (.identifier "outcome")))))
      [.call (.identifier "computation") [.identifier "environment"]])

/-- The computation that runs a computation and, where it fails, the computation that a handler
gives at its error, the call of {name}`computationTryCatch` at the computation and the handler. -/
def Monad.tryCatch : Implementation where
  template := .call (.closed computationTryCatch) [.argument 0, .argument 1]
  trust := .assumption "`tryCatch(c, h)` gives the outcome of `c` where it succeeds, and the \
    outcome of the computation that `h` gives at the error of `c` where `c` fails"

end Translator.Target.JavaScript.Plain
