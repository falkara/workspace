/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Declaration.Basic

/-!
# Type Constructor

The module defines the reading of a type constructor of the theory into the declarations of the
core: its type lambda, by its type parameters and the tree of its object, and the instance of the
class of functors that it takes.
-/

public section

namespace Translator.Source.Lean

/-- Gives the declarations of the core that a type constructor takes, or refuses with the reason
where it has none. -/
def readTypeConstructor (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun _ typeParameters rest value? ↦ do
    let some value := value?
      | Lean.throwError (Refusal.render (.valuelessTypeConstructor subject.name))
    let .forallE _ domain _ _ := rest
      | Lean.throwError (Refusal.render (.noTypeConstructor subject.name))
    -- The type constructor takes a type lambda whose type applies it to the object of the
    -- lambda, as a functor does.
    Lean.Meta.withLocalDeclD `target domain fun target ↦ do
      let object := Lean.mkApp value target
      let object ← reify { subject.context with lambdaParameter := target.fvarId? }
        (fuelOf object) object
      return [.lambda subject.name (← subject.comment) typeParameters object,
        ← subject.instanceOf typeParameters]

end Translator.Source.Lean
