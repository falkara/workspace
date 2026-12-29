/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Type

import Translator.Target.JavaScript.Lowering.Declaration.Basic

/-!
# Type Lambda

The module defines the declaration of TypeScript that a functor on types or a type constructor of
the core takes, a type lambda by its object: an interface that extends the type constructor of the
runtime, such as the type lambda of Effect, with the object at the object of the lambda as its type.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives the declaration of TypeScript that a type lambda takes, given its naming, its
documentation, its type parameters, and its object. -/
def lowerTypeLambda (context : Context) (naming : Naming) (documentation : Core.Documentation)
    (typeParameters : List (Core.TypeParameter Core.Argument)) (object : Core.TypeTerm) :
    List JavaScript.Statement :=
  let typeParameters := orderedParametersOf typeParameters
  [.interface (some (documentationOf documentation)) true (typeNameOf naming)
    (typeParametersOf context [object] typeParameters)
    (some context.runtime.types.typeConstructor)
    [.property none "type" (lowerType context object)]]

end Translator.Target.JavaScript
