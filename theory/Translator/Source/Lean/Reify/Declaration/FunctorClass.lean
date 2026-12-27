/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Declaration.Basic

/-!
# Functor Class

The module defines the reading of a class of functors of the theory into a declaration of the core:
the fields of the type of the functors and the laws that its axioms state.
-/

public section

namespace Translator.Source.Lean

/-- Runs a computation on the fields of the type of the functors on types, with a local functor in
place of the action of the functor on types, named as the command {lit}`export_api` names
the field {lit}`obj` or else as the field, and the type of every other field that is no proof, as
{name}`normalizedOf` reads it, and the statement of every field that is an axiom, given the type of
the functors. -/
def functorFieldsOf {m : Type → Type} [Monad m] [MonadControlT Lean.MetaM m]
    [MonadLiftT Lean.MetaM m] {α : Type} (rules : List Translator.Source.Lean.Rule)
    (functorType : Lean.Expr)
    (computation : Lean.Expr → List (Lean.Name × Lean.Expr) → List (Lean.Name × Lean.Expr) →
      m α) : m α := do
  let .const structureName _ := functorType.getAppFn
    | monadLift (Lean.throwError (Refusal.render (.noFunctorType functorType)) : Lean.MetaM α)
  -- The type lambda stands for the action of the functor on types, the field `obj`.
  let name := (← monadLift (fieldNameOf structureName `obj : Lean.MetaM String)).toName
  Lean.Meta.withLocalDeclD name functorType fun functor ↦ do
    let (fields, axioms) ← monadLift (do
      let names := Lean.getStructureFieldsFlattened (← Lean.getEnv) structureName
        (includeSubobjectFields := false)
      let typed ← names.toList.mapM fun field ↦ do
        return (field, ← Lean.Meta.inferType (← Lean.Meta.mkProjection functor field))
      -- An axiom has no value in a target, and the action on types is the functor itself.
      let axioms ← typed.filterM fun (_, fieldType) ↦ Lean.Meta.isProp fieldType
      let fields ← typed.filterMapM fun (field, fieldType) ↦ do
        if ← Lean.Meta.isProp fieldType then return none
        if let .forallE _ (.sort _) (.sort _) _ := fieldType then return none
        return some (field, ← normalizedOf rules fieldType)
      return (fields, axioms) :
        Lean.MetaM (List (Lean.Name × Lean.Expr) × List (Lean.Name × Lean.Expr)))
    computation functor fields axioms

/-- Gives the tree of a morphism of an axiom of a functor: a variable by its name, an identity, a
composite, and the action of the functor on a morphism, or refuses with the reason where the
morphism has none or the fuel runs out. -/
def morphismOf (context : Reify.Context) (functor : Lean.Expr) :
    Nat → Lean.Expr → Lean.MetaM (Core.Morphism Tree)
  | 0, morphism => Lean.throwError (Refusal.render (.fuel morphism))
  | fuel + 1, morphism => do
    let rules := context.rules
    match morphism.getAppFn, morphism.getAppArgs with
    | .fvar parameter, #[] => return .parameter (← parameter.getUserName).toString
    | .const name _, #[_, _, object] =>
      unless Rule.isStructural rules .identityMorphism name do
        Lean.throwError (Refusal.render (.noMorphism morphism))
      return .identity (← reify context (fuelOf object) (← normalizedOf rules object))
    | .const name _, #[_, _, _, _, _, first, second] =>
      unless Rule.isStructural rules .composition name do
        Lean.throwError (Refusal.render (.noMorphism morphism))
      return .compose (← morphismOf context functor fuel first)
        (← morphismOf context functor fuel second)
    | .const name _, #[_, _, _, _, mapped, domain, codomain, inner] =>
      unless Rule.isStructural rules .functorMap name && mapped == functor do
        Lean.throwError (Refusal.render (.noMorphism morphism))
      return .map (← reify context (fuelOf domain) domain)
        (← reify context (fuelOf codomain) codomain) (← morphismOf context functor fuel inner)
    | _, _ => Lean.throwError (Refusal.render (.noMorphism morphism))

/-- Gives the tree of a law of a class of functors from the statement of an axiom, an equality of
two morphisms under its variables, the types as type variables and every other variable as a
parameter, with the object of the functor at which the law compares two values, or refuses with
the reason where the statement is no such equality. -/
def lawOf (context : Reify.Context) (structureName : Lean.Name) (functor : Lean.Expr)
    (field : Lean.Name) (statement : Lean.Expr) : Lean.MetaM (Core.Law Tree) := do
  let environment ← Lean.getEnv
  let documentation ← match Source.fieldCommentOf environment structureName field with
    | .ok documentation => pure documentation
    | .error refusal => Lean.throwError refusal.render
  let name ← fieldNameOf structureName field
  loop documentation name statement.getForallArity statement [] []
where
  /-- Takes the variables of the axiom one at a time, with at most as many steps as the axiom has
  variables. -/
  loop (documentation : Core.Documentation) (name : String) (remaining : Nat)
      (statement : Lean.Expr) (typeParameters : List String)
      (parameters : List (String × Tree)) : Lean.MetaM (Core.Law Tree) := do
    match remaining, statement with
    | remaining + 1, .forallE binder domain body binderInfo =>
      Lean.Meta.withLocalDecl binder binderInfo domain fun bound ↦ do
        if domain.isSort then
          loop documentation name remaining (body.instantiate1 bound)
            (typeParameters ++ [binder.toString]) parameters
        else
          let normalized ← normalizedOf context.rules domain
          loop documentation name remaining (body.instantiate1 bound) typeParameters
            (parameters ++ [(binder.toString, ← reify context (fuelOf normalized) normalized)])
    | _, _ =>
      let .app (.app (.app (.const ``Eq _) morphismType) left) right := statement
        | Lean.throwError (Refusal.render (.noEquality statement))
      let #[_, _, source, target] := morphismType.getAppArgs
        | Lean.throwError (Refusal.render (.noMorphismEquality statement))
      -- Two morphisms are equal where they give one value at every value of their source.
      let equivalence ←
        match ← parameterObjectOf context.rules (← normalizedOf context.rules target) with
        | some (_, object) => some <$> reify context (fuelOf object) object
        | none => pure none
      let normalizedSource ← normalizedOf context.rules source
      return {
        name
        documentation
        typeParameters
        parameters
        domain := ← reify context (fuelOf normalizedSource) normalizedSource
        equivalence
        left := ← morphismOf context functor unfoldingDepth left
        right := ← morphismOf context functor unfoldingDepth right }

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
      return [.functorClass subject.name (← subject.comment) (← binderNameOf functor)
        (← subject.fieldsOf structureName fields) laws]

end Translator.Source.Lean
