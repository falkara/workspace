/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Lowering.Declaration.Basic
import Translator.Target.JavaScript.Lowering.Polarity

/-!
# Curried Functor

The module defines the declarations of TypeScript that a curried functor of the core takes: an
interface that extends the type constructor of the runtime, such as the type lambda of Effect, with
its object at the object of the lambda as its type and a type parameter for the type it maps, after
an interface of the structure that its object gives where its declaration names the fields of the
structure.

## Implementation Notes

An object that is a structure whose fields the theory names takes an interface of its own, named as
the theory names the structure, with a type parameter for every field, as TypeScript refuses
{lit}`this['Target']` within a type literal.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives the declarations of TypeScript that a curried functor takes, given its naming, its
documentation, its type parameters, the type parameter of the type it maps, its object, and the
structure that its object gives, where its declaration names the fields of the structure. -/
def lowerCurriedFunctor (context : Context) (naming : Naming) (documentation : Core.Documentation)
    (typeParameters : List (Core.TypeParameter Core.Argument)) (parameter : String)
    (object : Core.TypeTerm) (record : Option (Core.Record Core.TypeTerm)) :
    List JavaScript.Statement :=
  let typeParameters := orderedParametersOf typeParameters
  let lambda := fun (type : JavaScript.TypeExpression) ↦ JavaScript.Statement.interface
    (some (documentationOf documentation)) true (typeNameOf naming)
    (typeParametersOf context [object] typeParameters ++
      [.mk (varianceOf context.parametersOf parameter [object]) parameter none none])
    (some context.runtime.types.typeConstructor)
    [.property none "type" type]
  match record with
  | none => [lambda (lowerType context object)]
  | some record =>
    [.interface (some (documentationOf record.documentation)) true record.name
        (record.parameters.map fun name ↦ .mk .covariant name none none) none
        (record.fields.map fun (name, documentation, parameterName) ↦
          .property (some (documentationOf documentation)) name
            (.reference (.identifier parameterName) [])),
      lambda (.reference (.identifier record.name) (record.arguments.map (lowerType context)))]

end Translator.Target.JavaScript
