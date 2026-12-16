/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.Effect.Type

import Translator.Target.Effect.Declaration.Basic

/-!
# Value

The module defines the declaration of TypeScript that a value of the core takes in Effect, a
constant of its type, which builds a structure by the constructor of the structure.
-/

public section

namespace Translator.Effect

/-- Gives the declaration of TypeScript that a value takes, given its naming, its documentation, its
type, and its value. -/
def lowerValue (context : Context) (naming : Naming) (documentation : Core.Documentation)
    (type : Core.TypeTerm) (value : Core.Value) : List TypeScript.Statement :=
  [.constant (some (documentationOf documentation)) true (valueNameOf naming)
    (some (lowerType context type))
    (initializerOf value fun structureName ↦
      .identifier (constructorNameOf (context.namingOf structureName)))]

end Translator.Effect
