/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Effect.Type

import Translator.Target.JavaScript.Effect.Declaration.Basic

/-!
# Structure

The module defines the declarations of TypeScript that a structure of the core with type parameters
or a field of a type other than data takes in Effect: an interface with a field for every field and
a constructor that gives a value as a caller writes it.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- Gives the declarations of TypeScript that a structure takes, given its naming, its documentation
and that of its constructor, its type parameters, and its fields. -/
def lowerStructure (context : Context) (naming : Naming)
    (documentation constructor : Core.Documentation)
    (typeParameters : List (Core.TypeParameter Core.Argument))
    (fields : List (Core.Field Core.TypeTerm)) : List JavaScript.Statement :=
  let typeParameters := orderedParametersOf typeParameters
  let typeName := typeNameOf naming
  let arguments := typeParameters.map fun parameter ↦
    JavaScript.TypeExpression.reference (.identifier parameter.name) []
  [.interface (some (documentationOf documentation)) true typeName
      (typeParametersOf context (fields.map (·.type)) typeParameters) none
      (membersOf context fields),
    .constant (some (documentationOf constructor)) true (constructorNameOf naming) none
      (.arrow (typeParameters.map fun parameter ↦ .mk .inferred parameter.name none none)
        [.mk (.identifier "fields") (some (.reference (.identifier typeName) arguments))] .inline
        none (.expression (.identifier "fields")))]

end Translator.Target.JavaScript.Effect
