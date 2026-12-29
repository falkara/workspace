/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Declaration.Basic

/-!
# Alias

The module defines the reading of an alias of the theory, a declaration whose value is a type of no
other subkind, into a declaration of the core: its type parameters and the tree of its value.
-/

public section

namespace Translator.Source.Lean

/-- Gives the declarations of the core that an alias takes, or refuses where it has no value. -/
def readAlias (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun _ typeParameters _ value? ↦ do
    let some value := value? | Lean.throwError (Refusal.render (.valuelessType subject.name))
    return [.alias subject.name (← subject.comment) typeParameters
      (← reify subject.context (fuelOf value) value)]

end Translator.Source.Lean
