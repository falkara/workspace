/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Lean.Reify.Declaration.Basic

/-!
# Structure

The module defines the reading of a structure of the theory that is no structure of data into a
declaration of the core: its type parameters and its fields, with the documentation of its
constructor.
-/

public section

namespace Translator.Lean

/-- Gives the declarations of the core that a structure that is no structure of data takes. -/
def readStructure (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun parameters typeParameters _ _ ↦ do
    let fields ← subject.fieldsOf subject.name (← fieldTypesOf subject.name parameters)
    -- The constructor of a structure without a schema gives the fields as they are.
    return [.structure subject.name (← subject.comment) (← subject.constructorBy "data")
      typeParameters fields]

end Translator.Lean
