/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Type

/-!
# Variance

The module defines the reading of the variance of a type parameter: the polarities at which the
parameter occurs in a type, and those at which every type parameter of a declaration occurs in what
the declaration holds, which a target that declares the variance of a type parameter reads.
-/

public section

namespace Translator.Source.Lean

/-- Gives the polarities of the type parameters of a constant whose former takes every argument at
a positive polarity: the options, the arrays, and the binary sums. -/
def covariancesOf (rules : List Translator.Source.Lean.Rule) (name : Lean.Name) :
    Option (List (List Bool)) :=
  match Rule.formerOf? rules name with
  | some .option | some .array => some [[true]]
  | some .sum => some [[true], [true]]
  | _ => none

mutual

/-- Gives the polarities at which a type parameter occurs in a type, {name}`true` for a positive
occurrence and {name}`false` for a negative one, given the polarity of the type, or refuses where
the fuel runs out. -/
def polaritiesOf (rules : List Translator.Source.Lean.Rule) :
    Nat → Lean.Expr → Bool → Lean.Expr → Lean.MetaM (List Bool)
  | 0, _, _, type => Lean.throwError (Refusal.render (.fuel type))
  | fuel + 1, parameter, positive, type => do
    match type with
    | .fvar _ => return if type == parameter then [positive] else []
    | .mdata _ inner => polaritiesOf rules fuel parameter positive inner
    | .forallE _ domain body _ =>
      return (← polaritiesOf rules fuel parameter (!positive) domain) ++
        (← polaritiesOf rules fuel parameter positive body)
    | _ =>
      -- A morphism takes its domain and gives its codomain, as a function type does.
      let morphism := match type.getAppArgs with
        | #[_, _, domain, codomain] =>
          if isApplicationOf rules .hom type then some (domain, codomain) else none
        | #[domain, codomain] =>
          if isApplicationOf rules .typeHom type then some (domain, codomain) else none
        | _ => none
      if let some (domain, codomain) := morphism then
        return (← polaritiesOf rules fuel parameter (!positive) domain) ++
          (← polaritiesOf rules fuel parameter positive codomain)
      -- An object of a functor whose declaration names its fields varies with every field alike.
      if let some record ← recordOf? rules type then
        return ← record.fields.flatMapM fun (_, _, fieldType) ↦ do
          polaritiesOf rules fuel parameter positive (← normalizedOf rules fieldType)
      -- An object of a functor that is a parameter varies with the functor in the direction of the
      -- natural transformation, so the functor occurs at the polarity of the object, while a
      -- target sees no variance of the type lambda, so every parameter in the object occurs at
      -- both polarities.
      if let some (functor, object) ← parameterObjectOf rules type then
        return (if functor == parameter then [positive] else []) ++
          (← polaritiesOf rules fuel parameter positive object) ++
          (← polaritiesOf rules fuel parameter (!positive) object)
      -- A computation varies with its value, its failure, and its requirements alike, as Effect
      -- declares `Effect.Effect`, whereas the requirements of the theory are read.
      if let .app (.app (.app (.const reader _) requirements) (.app (.const except _) failure))
          success := type then
        if Rule.formerOf? rules reader == some .reader &&
            Rule.formerOf? rules except == some .except then
          return (← polaritiesOf rules fuel parameter positive success) ++
            (← polaritiesOf rules fuel parameter positive failure) ++
            (← polaritiesOf rules fuel parameter positive requirements)
      let .const name _ := type.getAppFn | return []
      let variances ← match covariancesOf rules name with
        | some variances => pure variances
        | none => variancesOf rules fuel name
      (type.getAppArgs.toList.zip variances).flatMapM fun (argument, polarities) ↦
        polarities.flatMapM fun polarity ↦
          polaritiesOf rules fuel parameter (positive == polarity) argument

/-- Gives the polarities at which every type parameter of a declaration occurs in the fields of the
declaration where it is a structure, in the fields of the bundled structure that its value applies
where its value is one, in the object of its type lambda where it is a functor, and in its value
otherwise, or refuses where the fuel runs out. -/
def variancesOf (rules : List Translator.Source.Lean.Rule) :
    Nat → Lean.Name → Lean.MetaM (List (List Bool))
  | 0, name => Lean.throwError (Refusal.render (.fuel (Lean.mkConst name)))
  | fuel + 1, name => do
    parametersOf rules (← Lean.getConstInfo name) fun parameters rest value ↦ do
      let polaritiesIn := fun (types : List Lean.Expr) ↦
        parameters.toList.mapM fun parameter ↦
          types.flatMapM (polaritiesOf rules fuel parameter true)
      let environment ← Lean.getEnv
      if Lean.isStructure environment name && !Source.isAdopted environment name then
        return ← polaritiesIn ((← fieldTypesOf name parameters).map Prod.snd)
      let some value := value | polaritiesIn []
      if isFunctorType rules rest then
        return ← lambdaObjectOf rules value rest fun _ object ↦ polaritiesIn [object]
      if let .forallE _ domain _ _ := rest then
        if isTypeConstructorType rest then
          return ← Lean.Meta.withLocalDeclD `target domain fun target ↦
            polaritiesIn [Lean.mkApp value target]
      -- The fields of a bundled structure name its type parameters, which exist only while the
      -- fields are read, so the polarities are taken there.
      if (← bundledOf value).isSome then
        bundledFieldsOf rules value fun _ fields ↦ polaritiesIn (fields.map Prod.snd)
      else polaritiesIn [value]

end

end Translator.Source.Lean
