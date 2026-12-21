/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Effect.Declaration

import Translator.Target.JavaScript.Lowering.Body
import Translator.Target.JavaScript.Lowering.Declaration.Basic
import Translator.Target.JavaScript.Lowering.Signature
import Translator.Target.JavaScript.Lowering.Term
import Translator.Target.JavaScript.Name

/-!
# Module

The module defines the declarations of TypeScript of a module of the core, the module of the
package itself: every declaration in the order of the module, every function with its
implementation alone, which carries its documentation and its type, and every instance with the
action of its functor with its implementation.

## Implementation Notes

An instance takes the type parameters of its functor and an instance of every functor among them,
such as the functors of a composite, whose action on morphisms it applies, named as the functor in
camel case, as TypeScript names a value. The file implements an instance by the constructor of the
class of functors, which takes the type of the instance explicitly, as TypeScript infers no type
lambda from the action.
-/

public section

namespace Translator.Target.JavaScript.Effect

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

/-- Gives the declarations of TypeScript of a module of the core, every declaration in the order of
the module, given the functions that the modules of the package declare, by their modules and their
names, and the bundled structures of the other modules of the theory: a function with its
implementation alone, which carries its documentation and its type, and an instance with its
implementation, with the documentation of every function that Effect derives, or refuses with the
reason of the first body without an implementation or function without a documentation. -/
def lowerModule (context : Context) (comments : DerivedComments)
    (module : Core.Module Core.TypeTerm Core.Argument)
    (functions : List (Lean.Name × String) := []) (bundles : List Lean.Name := []) :
    Except Refusal (List JavaScript.Statement) := do
  let bundles := bundles ++ module.declarations.filterMap fun
    | .bundled reference .. => some reference
    | _ => none
  module.declarations.flatMapM fun declaration ↦ do
    match declaration with
    | .function reference documentation typeParameters bundledParameters monad signature
        (some body) =>
      return [← implementationOf context bundles functions reference
        (← functionCommentOf comments reference documentation monad)
        (typeParameters ++ bundledParameters) monad signature body]
    -- A function without a body is no declaration of a module, as a function of the theory takes
    -- its body from the theory or a refusal.
    | .function .. => return []
    | .instance reference typeParameters (some body) =>
      return (← lowerDeclaration context comments module.functorClass declaration) ++
        (← instanceImplementationOf context module.functorClass reference
          (← comments reference .instance "") typeParameters body)
    | _ => lowerDeclaration context comments module.functorClass declaration

end Translator.Target.JavaScript.Effect
