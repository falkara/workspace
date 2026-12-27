/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Declaration.Basic

/-!
# Functor

The module defines the reading of a functor on types of the theory into the declarations of the
core: its type lambda, by its type parameters and the tree of its object, and the instance of the
class of functors that it takes.
-/

public section

namespace Translator.Source.Lean

/-- Gives the declarations of the core that a functor on types takes, or refuses with the reason
where it has none. -/
def readFunctor (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun _ typeParameters rest value? ↦ do
    let some value := value?
      | Lean.throwError (Refusal.render (.valuelessFunctor subject.name))
    lambdaObjectOf subject.rules value rest fun target object ↦ do
      let object ← reify { subject.context with lambdaParameter := target.fvarId? }
        (fuelOf object) object
      return [.lambda subject.name (← subject.comment) typeParameters object,
        ← subject.instanceOf typeParameters]

end Translator.Source.Lean
