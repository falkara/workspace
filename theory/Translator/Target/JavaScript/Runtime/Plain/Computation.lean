/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Syntax

/-!
# Computation

The module defines the computation of the runtime of plain objects of the target JavaScript: a
function of its environment that gives the object of its success or of its failure, and the
expressions by which every operation of the monad builds one.

## Implementation Notes

A computation is a function of its environment that gives either the object
{lit}`{ _tag: "Success", value }` or the object {lit}`{ _tag: "Failure", error }`, the monad that
reads an environment and may fail, so it needs no library.

Every operation of a computation is a closed arrow function that the template calls at the
arguments, so no argument lies under a name that the template binds, and the arrow functions take
an expression as their bodies, as the check of a closed expression reads no block. A value that a
body reads twice is the parameter of an arrow function that the body calls at once.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The parameter of an arrow function of one parameter, by its name, without a type. -/
def parameterOf (name : String) : Parameter :=
  .mk (.identifier name) none

/-- The object of the success of a computation with its value. -/
def successOf (value : Expression) : Expression :=
  .parenthesized (.object [.mk none "_tag" (.literal (.string "Success")), .mk none "value" value])

/-- The object of the failure of a computation with its error. -/
def failureOf (error : Expression) : Expression :=
  .parenthesized (.object [.mk none "_tag" (.literal (.string "Failure")), .mk none "error" error])

/-- Gives the expression that runs a computation in the environment and gives the value of a body
at the object of its outcome, bound to a name, where the computation succeeds, and the object of
its outcome where it fails. -/
def onSuccessOf (computation name : String) (body : Expression) : Expression :=
  .call
    (.parenthesized (.arrow [] [parameterOf name] .inline none (.expression
      (.conditional
        (.binary .strictEquals (.member (.identifier name) "_tag") (.literal (.string "Success")))
        body (.identifier name)))))
    [.call (.identifier computation) [.identifier "environment"]]

/-- Gives the expression that binds a name to the computation that a thunk gives, called at no
argument, and gives the value of a body, so a body that runs the computation reads the thunk
once. -/
def forcedOf (thunk name : String) (body : Expression) : Expression :=
  .call (.parenthesized (.arrow [] [parameterOf name] .inline none (.expression body)))
    [.call (.identifier thunk) []]

/-- Gives the closed arrow function of parameters that gives the computation of a body in the
environment. -/
def computationOf (parameters : List String) (body : Expression) : Expression :=
  .parenthesized (.arrow [] (parameters.map parameterOf) .inline none (.expression
    (.arrow [] [parameterOf "environment"] .inline none (.expression body))))

end Translator.Target.JavaScript.Plain
