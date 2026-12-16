/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.Effect.Type

import Translator.Target.Effect.Declaration.Basic

/-!
# Alias

The module defines the declaration of TypeScript that a type alias of the core takes in Effect, a
type alias.
-/

public section

namespace Translator.Effect

/-- Gives the declaration of TypeScript that a type alias takes, given its naming, its
documentation, its type parameters, and its type. -/
def lowerAlias (context : Context) (naming : Naming) (documentation : Core.Documentation)
    (typeParameters : List (Core.TypeParameter Core.Argument)) (type : Core.TypeTerm) :
    List TypeScript.Statement :=
  let typeParameters := orderedParametersOf typeParameters
  [.typeAlias (some (documentationOf documentation)) true (typeNameOf naming)
    (typeParametersOf context [type] typeParameters) (lowerType context type)]

end Translator.Effect
