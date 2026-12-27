/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Refusal
public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Lowering.Declaration.Basic
import Translator.Target.JavaScript.Lowering.Signature
import Translator.Target.JavaScript.Lowering.Term

/-!
# Body

The module defines the implementation that a function of the core with a body takes: a constant of
the type that its arrow function gives, an arrow function of its type parameters and of its
parameters, each with its type, that gives the body of the function, as the term of the body takes
it, at the type of the result of the function. Where a pipe applies the functions of the runtime, as
in Effect, a function that is an operation on a type takes its two signatures as its type and the
arrow function as the implementation of {lit}`Function.dual`, and a function whose last parameter is
a stream takes an overloaded declaration instead, the two signatures of its interface and an
implementation whose last parameter is optional, which gives a function that waits for the stream
where the stream is missing, so that a stream pipes into it.

## Implementation Notes

The arrow function annotates every parameter and its result, as its signature gives them, so a
function inside the body, such as the structure of a coalgebra, takes the types of its parameters
from the result.

A bundled structure is the call of the primitive constructor of its module on the object of its
fields, which takes the types of the fields from the result, and every other structure and every
function that the body names lies in the module of its declaration.

A function whose last parameter is a stream takes the channels {lit}`E` and {lit}`R` of the stream,
which the theory does not state, and passes them on to the stream it gives, as its signature does.
A function at the monad of the computations takes the channels of every parameter that names the
monad apart, and its result their unions, as its signature does. The channels add no trust:
TypeScript checks that the body gives the stream or the effect of the channels, as every function of
Effect that a rule names gives the channels of what it takes. {lit}`Function.dual` cannot write a
function whose last parameter is a stream, as it passes the value that a pipe applies it to first,
while the function takes the stream last.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives the implementation of a function of the core with a body, which carries its signature
itself, given the bundled structures of its module and the functions that the modules of the
package declare, by their modules and their names, or refuses where the body names fewer
parameters than the signature, a parameter takes the name {lit}`undefined` or a name that the
implementation takes for its own, or the lowering of the body refuses. -/
def implementationOf (context : Context) (bundles : List Lean.Name)
    (functions : List (Lean.Name × String)) (declaration : Lean.Name)
    (documentation : Core.Documentation) (typeParameters : List String)
    (monad : Option Core.FunctionMonad) (signature : Core.TypeTerm) (body : Core.Body) :
    Except Refusal JavaScript.Statement := do
  let naming := functionNamingOf context.runtime monad (context.namingOf declaration)
  let (parameters, result) := parametersAndResultOf signature
  unless parameters.length == body.parameters.length do
    throw (.bodyParameters declaration)
  -- The one value of the type of one value is the name `undefined`, which a parameter of that name
  -- would capture.
  if body.parameters.contains "undefined" then throw .undefinedBinder
  let form := formIn context.runtime parameters result
  -- The parameters take the names of the body, and every type parameter and channel of the
  -- signature, without its default where overloads give the defaults, and with it in a plain
  -- function, which has no overloads.
  let lowered := signatureOf context typeParameters monad signature
  let written := (body.parameters.zip lowered.parameters).map fun (name, parameter) ↦
    match parameter with
    | .mk _ type => JavaScript.Parameter.mk (.identifier name) type
  let generics := lowered.typeParameters.map fun
    | .mk variance name constraint default => JavaScript.TypeParameter.mk variance name constraint
      (if form == .plain then default else none)
  -- The channels take the names `E`, `R`, `E2`, `R2`, and so on, and the body that waits for a
  -- stream the name `piped`, for their own.
  let ordinary := typeParameters.filter fun parameter ↦ !lowered.channels.flatten.contains parameter
  let reserved := lowered.channels.flatten ++
    (if form == .pipeable then ["E", "R", "piped"] else [])
  for name in reserved do
    if ordinary.contains name || body.parameters.contains name then
      throw (.reservedName declaration name)
  let termContext : TermContext :=
    { theory := context.theory, namingOf := context.namingOf
      parametersOf := context.parametersOf, readers := []
      module := some context.mainModule, bundles, functions, monad, runtime := context.runtime }
  let loweredBody := arrowBodyOf (← lowerBody termContext body.term)
  let resultType := lowered.result
  -- The signatures of the interface of the function, the one with the stream and the one that waits
  -- for it, or the one with the value and the one that a pipe applies.
  let members := match functionStatementOf context (documentationOf documentation)
      (typeNameOf naming) typeParameters monad signature with
    | .interface _ _ _ _ _ members => members
    | _ => []
  match form, body.parameters.getLast?, written.getLast? with
    | .pipeable, some last, some lastParameter => do
      let name := valueNameOf naming
      pure (JavaScript.Statement.function (some (documentationOf documentation)) true name
        members generics written true
        (some (.union [resultType, .function [] [lastParameter] resultType]))
        (.returnWhen (.binary .strictEquals (.identifier last) (.identifier "undefined"))
            (.arrow [] [.mk (.identifier "piped") none] .inline none
              (.expression (.call (.identifier name)
                ((body.parameters.dropLast.map .identifier) ++ [.identifier "piped"])))) ::
          statementsOf loweredBody))
    | _, _, _ =>
      let arrow := JavaScript.Expression.arrow generics written .lines (some resultType)
        loweredBody
      let value := if form == .dual then
          JavaScript.Expression.call (.symbol (.effect "Function" "dual"))
            [.literal (.number parameters.length), arrow]
        else arrow
      -- A module declares no type of a signature, so a function that a pipe applies takes the type
      -- of its two signatures and every other function the type that its arrow gives.
      pure (.constant (some (documentationOf documentation)) true (valueNameOf naming)
        (if form == .dual then some (.object members) else none) value)

end Translator.Target.JavaScript
