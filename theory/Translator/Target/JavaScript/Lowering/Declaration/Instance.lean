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
import Translator.Target.JavaScript.Name

/-!
# Instance

The module defines the implementation of the instance of the class of functors that a functor of the
core takes, from the action of the functor on a morphism at a value.

## Implementation Notes

An instance takes the type parameters of its functor and an instance of every functor among them,
such as the functors of a composite, whose action on morphisms it applies, named as the functor in
camel case, as TypeScript names a value. The file implements an instance by the constructor of the
class of functors, which takes the type of the instance explicitly, as TypeScript infers no type
lambda from the action.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives the implementation of the instance of the class of functors that a functor takes, from the
action of the functor on a morphism at a value: a function of the instances of the functors among
the type parameters that gives the instance that the constructor of the class makes from the
action, a function of the morphism that gives a function of the value, under the name of the
instance, with {lit}`_` after it and exported under the name itself where JavaScript reserves the
name, or refuses where the lowering of the action refuses. -/
def instanceImplementationOf (context : Context) (functorClass : Option Lean.Name)
    (declaration : Lean.Name) (documentation : Core.Documentation)
    (typeParameters : List (Core.TypeParameter Core.Argument)) (body : Core.Body) :
    Except Refusal (List JavaScript.Statement) := do
  let naming := context.namingOf declaration
  let typeParameters := orderedParametersOf typeParameters
  let (parameters, instanceType) := instanceSignatureOf context functorClass naming
    typeParameters
  let [morphism, value] := body.parameters | throw (.bodyParameters declaration)
  -- An action that gives an object takes it between parentheses, which TypeScript would read as a
  -- block otherwise.
  let action ← match ← lowerBody
      { theory := context.theory, namingOf := context.namingOf
        parametersOf := context.parametersOf, readers := []
        module := some context.mainModule, runtime := context.runtime } body.term with
    | .expression (.object properties) => pure (.expression (.parenthesized (.object properties)))
    | action => pure action
  -- A morphism that the action never applies takes its name after `_`, as Oxlint takes such a name
  -- for a parameter that is meant to stay unused.
  let instances := parameters.filterMap fun
    | .mk (.identifier name) _ => some name
    | _ => none
  let unused := match action with
    | .expression expression => JavaScript.isClosed (value :: instances) 64 expression
    | .block _ => false
  let make := match functorClass with
    | some functorClass =>
      let classNaming := context.namingOf functorClass
      theoryMemberOf context.theory context.mainModule classNaming (constructorNameOf classNaming)
    | none => .identifier "make"
  let instanceArgument := match instanceType with
    | .reference _ [argument] => [argument]
    | _ => []
  let value := JavaScript.Expression.arrow (typeParameters.map (typeParameterOf context .inferred))
    parameters .inline (some instanceType)
    (.expression (.call (.instantiation make instanceArgument)
      [.object [.mk none "map" (.arrow []
        [.mk (.identifier (if unused then s!"_{morphism}" else morphism)) none] .inline none
        (.expression (.arrow [] [.mk (.identifier value) none] .inline none action)))]]))
  let name := instanceNameOf (functorClass.map context.namingOf) naming
  let reserved := JavaScript.reservedWords.contains name
  let binding := JavaScript.unreservedOf name
  return [.constant (some (documentationOf documentation)) (!reserved) binding none value] ++
    if reserved then [.exportAs binding name] else []

end Translator.Target.JavaScript
