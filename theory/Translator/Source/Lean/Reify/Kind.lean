/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Source.Lean.Rule

import Translator.Source.Lean.Reify.Type

/-!
# Kind

The module defines the kinds of the declarations of the theory, a type, a function, and a value,
the subkinds of a type, the evidence that the reading of a declaration finds of its kind, and the
reading of the kind of a declaration with its evidence.

## Implementation Notes

The evidence of a kind is a type that the kind gives, so the reading of a declaration of a kind
takes what the reading of its kind has found and finds it no second time. A kind whose reading finds
nothing beyond the kind itself takes the unit as its evidence.

The kinds are read by one decision, as a declaration is of the first kind that it fits: a bundled
structure is a type as well, and a class of functors is a type whose value applies a structure.
-/

public section

namespace Translator.Source.Lean

/-- Gives the type of the functors on types that a curried functor gives, a functor from types or
from their opposite into the functors on types, such as {lit}`Type u ⥤ Type u ⥤ Type u`, where the
type is the type of one. -/
def curriedTargetOf? (rules : List Translator.Source.Lean.Rule) (type : Lean.Expr) :
    Option Lean.Expr :=
  match type.getAppArgs with
  | #[source, _, target, _] =>
    let fromTypes := match source with
      | .sort _ => true
      | .app (.const opposite _) (.sort _) => Rule.isStructural rules .opposite opposite
      | _ => false
    if isApplicationOf rules .functor type && fromTypes && isFunctorType rules target then
      some target
    else none
  | _ => none

/-- A subkind of a type of the theory, which a target writes in a form of its own. -/
inductive TypeKind where
  /-- A structure of data. -/
  | dataStructure
  /-- A structure that takes type parameters or a field of a type other than data. -/
  | structure
  /-- A refinement of a type by a condition. -/
  | refinement
  /-- A bundled structure: a type whose value applies a structure with a field whose value is a
  type, such as {lit}`Endofunctor.Coalgebra (𝟭 (Type u))`. -/
  | bundled
  /-- An alias, a declaration whose value is a type of no other subkind. -/
  | alias
  /-- A functor on types, such as {lit}`Limits.Types.binaryProductFunctor.obj B`. -/
  | functor
  /-- A curried functor, a functor from types into the functors on types, such as
  {lit}`Limits.Types.binaryProductFunctor`. -/
  | curriedFunctor
  /-- A class of functors, a type whose value is the type of the functors on types, such as
  {lit}`CategoryTheory.Functor (Type u) (Type u)`. -/
  | functorClass
  /-- A type constructor, a declaration whose value is a function from types to types, such as the
  monad {lit}`ReaderT R (Except E)`. -/
  | typeConstructor

/-- A kind of declaration of the theory: a type, of a subkind, a function, or a value. -/
inductive DeclarationKind where
  /-- A type, of a subkind. -/
  | type (subkind : TypeKind)
  /-- A function, a declaration that takes parameters beyond its type parameters, or type
  parameters alone where its type is no function, such as the identity machine of every type of
  values, which a target writes as a function without parameters, as a constant of a target takes
  no type parameters. -/
  | function
  /-- A value, a declaration that takes no parameters. -/
  | value

/-- Gives the word that names a subkind of a type. -/
def TypeKind.word : TypeKind → String
  | .dataStructure => "dataStructure"
  | .structure => "structure"
  | .refinement => "refinement"
  | .bundled => "bundled"
  | .alias => "alias"
  | .functor => "functor"
  | .curriedFunctor => "curriedFunctor"
  | .functorClass => "functorClass"
  | .typeConstructor => "typeConstructor"

/-- Gives the word that names a kind of declaration in the diagnostics of a library, the word of
its subkind for a type. -/
def DeclarationKind.word : DeclarationKind → String
  | .type subkind => subkind.word
  | .function => "function"
  | .value => "value"

/-- The evidence of a refinement: the type that it refines and the condition that it refines the
type by. -/
structure RefinementEvidence where
  /-- The type that the refinement refines. -/
  base : Lean.Expr
  /-- The declaration of the condition. -/
  condition : Lean.Name

/-- The evidence of a bundled structure: the structure that its value applies. -/
structure BundledEvidence where
  /-- The structure that the value of the bundled structure applies. -/
  applied : Lean.Name

/-- The evidence that the reading of a type finds of its subkind. -/
@[expose]
def TypeKind.Evidence : TypeKind → Type
  | .refinement => RefinementEvidence
  | .bundled => BundledEvidence
  | _ => Unit

/-- The evidence that the reading of a declaration finds of its kind, that of its subkind for a
type. -/
@[expose]
def Evidence : DeclarationKind → Type
  | .type subkind => subkind.Evidence
  | _ => Unit

/-- Gives the kind of a declaration of the theory with the evidence of the kind. -/
def classify (name : Lean.Name) : Lean.MetaM ((kind : DeclarationKind) × Evidence kind) := do
  let rules ← rulesOf
  let environment ← Lean.getEnv
  if Lean.isStructure environment name && !Source.isAdopted environment name then
    return if ← isData rules unfoldingDepth name then ⟨.type .dataStructure, ()⟩
      else ⟨.type .structure, ()⟩
  if let some (base, condition) ← refinementOf name then
    return ⟨.type .refinement, { base, condition }⟩
  parametersOf rules (← Lean.getConstInfo name) fun parameters rest value ↦ do
      match rest with
      | .sort _ =>
        if let some value := value then
          if isFunctorType rules value then return ⟨.type .functorClass, ()⟩
          if let some applied ← bundledOf value then return ⟨.type .bundled, { applied }⟩
        return ⟨.type .alias, ()⟩
      | .forallE .. =>
        return if isTypeConstructorType rest && value.isSome then ⟨.type .typeConstructor, ()⟩
          else ⟨.function, ()⟩
      | _ =>
        if isFunctorType rules rest then return ⟨.type .functor, ()⟩
        if (curriedTargetOf? rules rest).isSome then return ⟨.type .curriedFunctor, ()⟩
        return if parameters.isEmpty then ⟨.value, ()⟩ else ⟨.function, ()⟩

/-- Gives the kind of a declaration of the theory. -/
def kindOf (name : Lean.Name) : Lean.MetaM DeclarationKind :=
  return (← classify name).1

end Translator.Source.Lean
