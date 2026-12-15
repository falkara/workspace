/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Lean.Reify.Declaration.Basic

/-!
# Data Structure

The module defines the reading of a structure of data of the theory into a declaration of the core:
its fields, with the documentation of its schema and of its constructor.
-/

public section

namespace Translator.Lean

/-- Gives the declarations of the core that a structure of data takes. -/
def readDataStructure (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun parameters _ _ _ ↦ do
    let fields ← subject.fieldsOf subject.name (← fieldTypesOf subject.name parameters)
    -- The constructor that the binding names brands the fields without a check.
    return [.data subject.name (← subject.comment) (← subject.derived .schema)
      (← subject.constructorBy "unsafe") fields]

end Translator.Lean
