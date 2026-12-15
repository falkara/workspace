/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Lean.Reify.Declaration.Basic

/-!
# Functor Class

The module defines the reading of a class of functors of the theory into a declaration of the core:
the fields of the type of the functors and the laws that its axioms state, with the documentation
of its constructor and of its axioms.
-/

public section

namespace Translator.Lean

/-- Gives the declarations of the core that a class of functors takes, or refuses with the reason
where it has none. -/
def readFunctorClass (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun _ _ _ value? ↦ do
    let some value := value? | Lean.throwError (Refusal.render (.valuelessType subject.name))
    let .const structureName _ := value.getAppFn
      | Lean.throwError (Refusal.render (.appliesNoStructure subject.name))
    functorFieldsOf subject.rules value fun functor fields axioms ↦ do
      let laws ← axioms.mapM fun (field, statement) ↦
        lawOf subject.context structureName functor field statement
      return [.functorClass subject.name (← subject.comment) (← subject.constructorBy "data")
        (← subject.derived .axioms)
        (← binderNameOf functor) (← subject.fieldsOf structureName fields) laws]

end Translator.Lean
