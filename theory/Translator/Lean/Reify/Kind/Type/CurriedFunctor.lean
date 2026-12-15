/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Lean.Reify.Declaration.Basic

import Translator.Lean.Reify.Kind

/-!
# Curried Functor

The module defines the reading of a curried functor of the theory into the declarations of the
core: its type lambda, by its type parameters, the type parameter of its object, the tree of its
object, and the record of the structure that the object gives, and the instance of the class of
functors that it takes.
-/

public section

namespace Translator.Lean

/-- Gives the declarations of the core that a curried functor takes, or refuses with the reason
where it has none. -/
def readCurriedFunctor (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun _ typeParameters rest value? ↦ do
    let name := subject.name
    let rules := subject.rules
    let context := subject.context
    let some value := value? | Lean.throwError (Refusal.render (.valuelessFunctor name))
    let some targetType := curriedTargetOf? rules rest
      | Lean.throwError (Refusal.render (.noCurriedFunctor name))
    -- The object of the curried functor takes a type parameter after those of the declaration.
    curriedObjectOf rules name value rest fun parameter functor ↦
      lambdaObjectOf rules functor targetType fun target object ↦ do
        let objectContext := { context with lambdaParameter := target.fvarId? }
        let record ← curriedRecordOf objectContext name object
        let objectParameter ← typeParameterOf context parameter
        return [.curried name (← subject.comment) typeParameters objectParameter.name
            (← reify objectContext (fuelOf object) object) record,
          ← subject.instanceOf (typeParameters ++ [objectParameter])]

end Translator.Lean
