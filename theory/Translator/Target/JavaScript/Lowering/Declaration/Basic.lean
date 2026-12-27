/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Lowering.Polarity
import Translator.Target.JavaScript.Lowering.Signature

/-!
# Declaration

The module defines what the declarations of TypeScript of every kind of declaration of the core
share whatever the runtime: the documentation comment, the members and the type parameters that the
fields and the type parameters of a declaration take, and the signature of the instance of the
class of functors.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives the documentation comment of TypeScript that a documentation of the core takes. -/
def documentationOf (documentation : Core.Documentation) : JavaScript.Documentation :=
  { text := documentation.text, addresses := documentation.addresses }

/-- Gives the members of TypeScript that the fields of a structure take, each a read-only property
with its documentation comment. -/
def membersOf (context : Context) (fields : List (Core.Field Core.TypeTerm)) :
    List JavaScript.Member :=
  fields.map fun field ↦
    .property (some (documentationOf field.documentation)) field.name (lowerType context field.type)

/-- Gives the type parameters of TypeScript of a declaration, each with the variance at which it
occurs in the given types of the declaration. -/
def typeParametersOf (context : Context) (types : List Core.TypeTerm)
    (typeParameters : List (Core.TypeParameter Core.Argument)) : List JavaScript.TypeParameter :=
  typeParameters.map fun parameter ↦
    typeParameterOf context (varianceOf context.parametersOf parameter.name types) parameter

/-- Gives the parameters and the type of the instance of the class of functors that a functor
takes, given the class: an instance of every functor among the type parameters, named as the
functor in camel case, and the instance of the class at the functor. -/
def instanceSignatureOf (context : Context) (functorClass : Option Lean.Name)
    (naming : Naming) (typeParameters : List (Core.TypeParameter Core.Argument)) :
    List JavaScript.Parameter × JavaScript.TypeExpression :=
  let className := (functorClass.map (nameOf context)).getD (.identifier "")
  (typeParameters.filterMap fun parameter ↦
      if parameter.kind == .functor then
        some (.mk (.identifier parameter.name.decapitalize)
          (some (.reference className [.reference (.identifier parameter.name) []])))
      else none,
    .reference className
      [.reference (.identifier (typeNameOf naming))
        (typeParameters.map fun parameter ↦ .reference (.identifier parameter.name) [])])

end Translator.Target.JavaScript
