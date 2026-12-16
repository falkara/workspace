/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Effect.Type

import Translator.Target.JavaScript.Effect.Declaration.Basic
import Translator.Target.JavaScript.Effect.Shape

/-!
# Function

The module defines the declaration of TypeScript that a function of the core takes in Effect, the
declaration of its signature, named as the function at its monad.
-/

public section

namespace Translator.Target.JavaScript.Effect

/-- Gives the declaration of TypeScript that a function takes, given its naming, its documentation,
its type parameters and those of its bundled parameters, the monad that it is written at, where its
definition takes one, and its signature. -/
def lowerFunction (context : Context) (naming : Naming) (documentation : Core.Documentation)
    (typeParameters bundledParameters : List String) (monad : Option Core.FunctionMonad)
    (signature : Core.TypeTerm) : List JavaScript.Statement :=
  [functionStatementOf context (documentationOf documentation)
    (typeNameOf (functionNamingOf monad naming)) (typeParameters ++ bundledParameters) monad
    signature]

end Translator.Target.JavaScript.Effect
