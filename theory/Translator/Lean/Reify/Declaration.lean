/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Lean.Reify.Declaration.Basic
public import Translator.Lean.Reify.Kind

import Translator.Lean.Reify.Declaration.Alias
import Translator.Lean.Reify.Declaration.Bundled
import Translator.Lean.Reify.Declaration.CurriedFunctor
import Translator.Lean.Reify.Declaration.DataStructure
import Translator.Lean.Reify.Declaration.Function
import Translator.Lean.Reify.Declaration.Functor
import Translator.Lean.Reify.Declaration.FunctorClass
import Translator.Lean.Reify.Declaration.Refinement
import Translator.Lean.Reify.Declaration.Structure
import Translator.Lean.Reify.Declaration.TypeConstructor
import Translator.Lean.Reify.Declaration.Value

/-!
# Declaration

The module defines the reading of a declaration of the theory into the declarations of the core
whose types are trees: the reading finds the kind of the declaration with its evidence and hands
the declaration to the reading of its kind, and a type to that of its subkind, which a module of its
own under {lit}`Translator/Lean/Reify/Declaration` defines.

## Implementation Notes

The reading names every kind once, so a kind that no module reads stops the build rather than a
translation.
-/

public section

namespace Translator.Lean

/-- Gives the declarations of the core that the subject of a reading takes, given its kind and the
evidence of the kind. -/
def read (subject : Subject) :
    (kind : DeclarationKind) → Evidence kind → Lean.MetaM (List (Core.Declaration Tree Tree))
  | .type .dataStructure, _ => readDataStructure subject
  | .type .structure, _ => readStructure subject
  | .type .refinement, evidence => readRefinement subject evidence
  | .type .bundled, evidence => readBundled subject evidence
  | .type .alias, _ => readAlias subject
  | .type .functor, _ => readFunctor subject
  | .type .curriedFunctor, _ => readCurriedFunctor subject
  | .type .functorClass, _ => readFunctorClass subject
  | .type .typeConstructor, _ => readTypeConstructor subject
  | .function, _ => readFunction subject
  | .value, _ => readValue subject

/-- Gives the trees of the declarations of the core that a declaration of the theory takes, where
the theory gives it a counterpart: the declaration, and the instance of the class of functors that
a functor, a curried functor, or a type constructor takes, every function in a monad at the
identity monad alone where the reading takes it alone, or refuses with the reason where the
declaration has none. -/
def reifyDeclaration (name : Lean.Name) (identityAlone : Bool := false) :
    Lean.MetaM (List (Core.Declaration Tree Tree)) := do
  let environment ← Lean.getEnv
  unless (Export.describedOf environment).any (·.declaration == name) do
    Lean.throwError (Refusal.render (.notExported name))
  let rules ← rulesOf
  let subject : Subject :=
    { name, environment, rules, context := { rules, lambdaParameter := none }, identityAlone }
  let ⟨kind, evidence⟩ ← classify name
  read subject kind evidence

/-- Gives the trees of a module of the core that a module of the theory takes: the declarations of
the module that the theory gives a counterpart, in the order of their lines, every function in a
monad at the identity monad alone where the reading takes it alone, and the class of functors, where
the theory gives one a counterpart. -/
def reifyModule (module : Lean.Name) (identityAlone : Bool := false) :
    Lean.MetaM (Core.Module Tree Tree) := do
  let source := Source.moduleOf (← Lean.getEnv) module
  return {
    module
    declarations := ← source.declarations.flatMapM fun name ↦
      reifyDeclaration name identityAlone
    functorClass := ← functorClassOf }

end Translator.Lean
