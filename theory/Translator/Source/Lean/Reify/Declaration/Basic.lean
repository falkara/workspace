/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Type

import Translator.Source.Lean.Reify.Kind
import Translator.Source.Lean.Reify.Variance

/-!
# Basic

The module defines what the reading of a declaration of every kind shares: the type parameters of a
declaration with their defaults, the class of functors, and the subject of a reading, the
declaration with the documentation that the records of the theory give it.

## Implementation Notes

A category that is a parameter takes the category of types, as a target has no category but its
types and its functions, so the theory names a declaration of Mathlib as it stands and the reading
fixes the category.
-/

public section

namespace Translator.Source.Lean

/-- Gives the class of functors, the declaration whose value is the type of the functors on types,
where the theory gives one a counterpart. -/
def functorClassOf : Lean.MetaM (Option Lean.Name) := do
  let declarations := (Known.knownOf (← Lean.getEnv)).map (·.declaration)
  declarations.findM? fun name ↦ return (← kindOf name) matches .type .functorClass

/-- Gives the tree of the type parameter that a binder binds, by its name, its kind, and the tree of
its default value, where it takes one. -/
def typeParameterOf (context : Reify.Context) (parameter : Lean.Expr) :
    Lean.MetaM (Core.TypeParameter Tree) := do
  let type ← Lean.Meta.inferType parameter
  let default ← (← defaultOf? parameter).mapM fun default ↦ reify context (fuelOf default) default
  return {
    name := ← binderNameOf parameter
    kind := if isFunctorType context.rules type.cleanupAnnotations then .functor
      else if isTypeConstructorType type then .typeConstructor
      else .type
    default }

/-- Gives the tree of every type parameter of a declaration that the theory gives a counterpart,
in the order of the arguments that a type that names the declaration takes, each with the
polarities at which the declaration takes it, which a target that declares the variance of a type
parameter reads beside the type. -/
def declaredParametersOf (context : Reify.Context) (name : Lean.Name) :
    Lean.MetaM (List (Core.TypeParameter Tree × List Bool)) := do
  let variances ← variancesOf context.rules unfoldingDepth name
  parametersOf context.rules (← Lean.getConstInfo name) fun parameters _ _ ↦ do
    let typeParameters ← parameters.toList.mapM (typeParameterOf context)
    return typeParameters.zipIdx.map fun (parameter, index) ↦
      (parameter, variances[index]?.getD [])

/-- Gives the documentation that a reading of the records gives, or refuses with its reason. -/
def documentationOf (reading : Except Refusal Core.Documentation) :
    Lean.MetaM Core.Documentation := do
  match reading with
  | .ok documentation => return documentation
  | .error refusal => Lean.throwError refusal.render

/-- The subject of a reading: a declaration of the theory with what the reading of every kind reads
it by. -/
structure Subject where
  /-- The declaration of the theory. -/
  name : Lean.Name
  /-- The environment that holds the declaration. -/
  environment : Lean.Environment
  /-- The rules of the translator. -/
  rules : List Translator.Source.Lean.Rule
  /-- The context that the types of the declaration are read in. -/
  context : Reify.Context
  /-- Whether the reading takes every function in a monad at the identity monad alone. -/
  identityAlone : Bool

namespace Subject

/-- Gives the documentation of the declaration, or refuses with its reason. -/
def comment (subject : Subject) : Lean.MetaM Core.Documentation :=
  documentationOf (Source.commentOf subject.environment subject.name)

/-- Gives the instance of the class of functors that a functor takes, given its type parameters, or
refuses where the theory gives no class of functors. -/
def instanceOf (subject : Subject) (typeParameters : List (Core.TypeParameter Tree)) :
    Lean.MetaM (Core.Declaration Tree Tree) := do
  if (← functorClassOf).isNone then
    Lean.throwError (Refusal.render (.noInstanceClass subject.name))
  return Core.Declaration.instance subject.name typeParameters none

/-- Gives the fields of the core that the fields of a structure take, each by its name, its
documentation, and the tree of its type. -/
def fieldsOf (subject : Subject) (structureName : Lean.Name)
    (fields : List (Lean.Name × Lean.Expr)) : Lean.MetaM (List (Core.Field Tree)) :=
  fields.mapM fun (field, fieldType) ↦ do
    return {
      name := ← fieldNameOf structureName field
      documentation := ← documentationOf
        (Source.fieldCommentOf subject.environment structureName field)
      type := ← reify subject.context (fuelOf fieldType) fieldType : Core.Field Tree }

/-- Runs a computation on the parameters of the declaration, the trees of its type parameters, the
rest of its type, and its value, where it has one. -/
def withParameters {α : Type} (subject : Subject)
    (computation : Array Lean.Expr → List (Core.TypeParameter Tree) → Lean.Expr →
      Option Lean.Expr → Lean.MetaM α) : Lean.MetaM α := do
  parametersOf subject.rules (← Lean.getConstInfo subject.name) fun parameters rest value? ↦ do
    computation parameters (← parameters.toList.mapM (typeParameterOf subject.context)) rest value?

end Subject

end Translator.Source.Lean
