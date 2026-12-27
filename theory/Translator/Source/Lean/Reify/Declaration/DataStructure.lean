/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Declaration.Basic

/-!
# Data Structure

The module defines the reading of a structure of data of the theory into a declaration of the core,
its fields.
-/

public section

namespace Translator.Source.Lean

/-- Gives the declarations of the core that a structure of data takes. -/
def readDataStructure (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun parameters _ _ _ ↦ do
    let fields ← subject.fieldsOf subject.name (← fieldTypesOf subject.name parameters)
    return [.data subject.name (← subject.comment) fields]

end Translator.Source.Lean
