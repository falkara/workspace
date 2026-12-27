/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.AppBuilder
public import Lean.Structure
public import Translator.Source.Lean.Known
public import Translator.Source.Lean.Reify.Basic
public import Translator.Source.Lean.ToCore.Type

import Lean.Meta.WHNF

/-!
# Type

The module defines the reading of a type of the theory into its tree: the fields of structures, the
structures of data, the objects of functors whose declarations name their fields, the normal form
of a type, and its tree.

## Implementation Notes

The reading decides of no type whether it is a type of data, but asks the translation of the tree
that it reads, so one definition states the types of data, and a structure is one of data exactly
where the translation gives every field a type of data.

A declaration of Mathlib that a library exports, such as the coalgebras of an endofunctor or the
functor of binary products, is read as a declaration whose value is the declaration itself, so the
reading takes a structure as the class of the functors or as the root of the bundled structures
that apply it, and a functor by the declaration that names the fields of the structure that its
object reduces to.

An object of a functor reduces until it is an object of a functor that is a parameter, such as
{lit}`G.obj (F.obj X)` of a composite {lit}`F ⋙ G`, or of another functor that the theory gives a
counterpart, which reduces on its own, as a further step takes the object apart into the fields of
the functor. An object of a functor whose declaration names the fields of the structure it reduces
to, such as the product that the functor of binary products gives, stays an object, so the
declaration that names the fields stays with it, and a morphism {lit}`X ⟶ Y` of the category of
types stays a morphism rather than a function type, so the reading tells both apart from a product
and a function of any other kind.
-/

public section

namespace Translator.Source.Lean

/-- Gives the type and the condition of a refinement, a type of the theory whose value is a subtype
{lit}`{ value : T // condition value = true }` of a type {lit}`T` by a function {lit}`condition`
that the theory gives a counterpart, where the declaration is one. -/
def refinementOf (name : Lean.Name) : Lean.MetaM (Option (Lean.Expr × Lean.Name)) := do
  let some value := (← Lean.getConstInfo name).value? | return none
  let .app (.app (.const ``Subtype _) base) (.lam _ _ body _) := value | return none
  let .app (.app (.app (.const ``Eq _) (.const ``Bool _)) (.app (.const condition _) (.bvar 0)))
      (.const ``Bool.true _) := body
    | return none
  unless Known.isKnown (← Lean.getEnv) condition do return none
  return some (base, condition)

/-- Gives the type of every field of a structure, with the type parameters given in place of those
of the structure, or refuses where the type of a field depends on the structure. -/
def fieldTypesOf (name : Lean.Name) (parameters : Array Lean.Expr) :
    Lean.MetaM (List (Lean.Name × Lean.Expr)) := do
  (Lean.getStructureFields (← Lean.getEnv) name).toList.mapM fun field ↦ do
    match ← Lean.Meta.instantiateForall (← Lean.getConstInfo (name ++ field)).type
        parameters with
    | .forallE _ _ fieldType _ =>
      if fieldType.hasLooseBVars then
        Lean.throwError (Refusal.render (.dependentField (name ++ field)))
      return (field, fieldType)
    | _ => Lean.throwError (Refusal.render (.noField (name ++ field)))

/-- Gives the declaration that the theory gives a counterpart of the functor whose object a type
is, through the functors that a curried functor gives, such as {lit}`binaryProductFunctor` for
{lit}`(binaryProductFunctor.obj B).obj X`, or for the functor of Mathlib that the declaration
labels, where the theory gives one a counterpart. -/
def functorDeclarationOf? (environment : Lean.Environment)
    (rules : List Translator.Source.Lean.Rule) (type : Lean.Expr) : Option Lean.Name :=
  loop (type.approxDepth.toNat + 1) type
where
  /-- Takes the functor of the object one step at a time, each a strict part of the last, so the
  depth of the type bounds the steps. -/
  loop : Nat → Lean.Expr → Option Lean.Name
    | 0, _ => none
    | fuel + 1, type =>
      match type.getAppFn, type.getAppArgs[4]? with
      | .const name _, some functor =>
        if Rule.isStructural rules .functorObject name then loop fuel functor
        else labelled name
      | .const name _, none => labelled name
      | _, _ => none
  /-- Gives the declaration that labels a constant, where the theory gives one a counterpart. -/
  labelled (name : Lean.Name) : Option Lean.Name :=
    (Known.knownOf environment).findSome? fun declared ↦
      if Export.labels environment declared.declaration name then
        some declared.declaration
      else none

/-- Gives an object of a functor reduced until it is an object of a functor that is a parameter or
of another functor that the theory gives a counterpart. -/
def reducedOf (rules : List Translator.Source.Lean.Rule) (type : Lean.Expr) :
    Lean.MetaM Lean.Expr := do
  let environment ← Lean.getEnv
  Lean.Meta.whnfHeadPred type fun part ↦
    return (← parameterObjectOf rules part).isNone &&
      (part == type || (functorDeclarationOf? environment rules part).isNone)

/-- The object of a functor whose declaration names the fields of the structure it reduces to. -/
structure Record where
  /-- The declaration of the functor, which names the fields. -/
  declaration : Lean.Name
  /-- The structure that the object reduces to. -/
  structureName : Lean.Name
  /-- The arguments of the structure. -/
  arguments : Array Lean.Expr
  /-- Every field of the structure, by its name in the structure, the name that the declaration
  gives it or else its name, and its type. -/
  fields : List (Lean.Name × String × Lean.Expr)

/-- Gives the record of an object of a functor whose declaration names the fields of the structure
it reduces to, such as the product that the functor of binary products gives, where the type is
one. -/
def recordOf? (rules : List Translator.Source.Lean.Rule) (type : Lean.Expr) :
    Lean.MetaM (Option Record) := do
  unless isApplicationOf rules .functorObject type || isApplicationOf rules .fromOpposite type do
    return none
  let environment ← Lean.getEnv
  let some declaration := functorDeclarationOf? environment rules type | return none
  let reduced ← reducedOf rules type
  let .const structureName _ := reduced.getAppFn | return none
  unless reduced != type && Lean.isStructure environment structureName &&
      (Lean.getStructureFields environment structureName).any fun field ↦
        (Export.nameOf? environment declaration field).isSome do
    return none
  let fields ← fieldTypesOf structureName reduced.getAppArgs
  return some {
    declaration
    structureName
    arguments := reduced.getAppArgs
    fields := fields.map fun (field, fieldType) ↦
      (field, (Export.nameOf? environment declaration field).getD field.toString,
        fieldType) }

/-- Gives a type of the theory in normal form: every object of a functor reduced, but the object of
a functor whose declaration names its fields and the morphism of the category of types, whose parts
alone take the normal form, or refuses where the fuel runs out. -/
def normalizedOf (rules : List Translator.Source.Lean.Rule) (type : Lean.Expr) :
    Lean.MetaM Lean.Expr :=
  loop (fuelOf type) type
where
  /-- Takes the type apart one node at a time, with a step of the fuel for every node and every
  reduction. -/
  loop : Nat → Lean.Expr → Lean.MetaM Lean.Expr
    | 0, type => Lean.throwError (Refusal.render (.fuel type))
    | fuel + 1, type => do
      match type with
      | .forallE name domain body info =>
        return .forallE name (← loop fuel domain) (← loop fuel body) info
      | _ =>
        if let some (_, object) ← parameterObjectOf rules type then
          return Lean.mkAppN type.getAppFn (type.getAppArgs.pop.push (← loop fuel object))
        match type.getAppArgs with
        | #[category, quiver, domain, codomain] =>
          if isApplicationOf rules .hom type then
            return Lean.mkAppN type.getAppFn
              #[category, quiver, ← loop fuel domain, ← loop fuel codomain]
        | #[domain, codomain] =>
          if isApplicationOf rules .typeHom type then
            return Lean.mkAppN type.getAppFn #[← loop fuel domain, ← loop fuel codomain]
        | _ => pure ()
        if isApplicationOf rules .functorObject type ||
            isApplicationOf rules .fromOpposite type then
          if (← recordOf? rules type).isSome then return type
          let reduced ← reducedOf rules type
          if reduced == type then return type
          return ← loop fuel reduced
        let arguments := type.getAppArgs
        if arguments.isEmpty then return type
        return Lean.mkAppN type.getAppFn (← arguments.mapM (loop fuel))

/-- Gives every argument that a declaration of the theory takes, in the order of its binders,
leaving out every instance of a class, such as {lit}`Monad m`, each with whether its parameter is a
type constructor, which no argument past the binders of the declaration is, such as the state space
of a kind of system. -/
def declaredArgumentsOf (name : Lean.Name) (arguments : List Lean.Expr) :
    Lean.MetaM (List (Lean.Expr × Bool)) := do
  let information ← Lean.getConstInfo name
  let levels ← information.levelParams.mapM fun _ ↦ Lean.Meta.mkFreshLevelMVar
  loop (information.instantiateTypeLevelParams levels) arguments
where
  /-- Takes the binders of the type of the declaration and the arguments one at a time. -/
  loop (type : Lean.Expr) : List Lean.Expr → Lean.MetaM (List (Lean.Expr × Bool))
    | [] => return []
    | argument :: rest => do
      let .forallE _ domain body binderInfo := type
        | return (argument :: rest).map fun argument ↦ (argument, false)
      let next := body.instantiate1 argument
      if binderInfo == .instImplicit then return ← loop next rest
      return (argument, isTypeConstructorType domain) :: (← loop next rest)

/-- Runs a computation on the fields of a bundled structure that a type of the theory applies, with
a type parameter in place of every field whose value is a type, named as the command
{lit}`export_api` names it or else as the field, and the type of every other field, with
every such type parameter in place of the projection of its field, as {name}`normalizedOf` reads
it, or refuses where the type of a field depends on another field. -/
def bundledFieldsOf {m : Type → Type} [Monad m] [MonadControlT Lean.MetaM m]
    [MonadLiftT Lean.MetaM m] {α : Type} (rules : List Translator.Source.Lean.Rule)
    (type : Lean.Expr) (computation : List Lean.Expr → List (Lean.Name × Lean.Expr) → m α) :
    m α := do
  let .const structureName _ := type.getAppFn
    | monadLift (Lean.throwError (Refusal.render (.typeAppliesNoStructure type)) : Lean.MetaM α)
  Lean.Meta.withLocalDeclD `self type fun self ↦ do
    let fields := (Lean.getStructureFields (← (Lean.getEnv : Lean.MetaM _)) structureName).toList
    loop structureName self fields [] [] []
where
  /-- Takes the fields of the structure one at a time, the type parameters and the other fields in
  order. -/
  loop (structureName : Lean.Name) (self : Lean.Expr) (remaining : List Lean.Name)
      (parameters : List Lean.Expr)
      (others : List (Lean.Name × Lean.Expr)) (replacements : List (Lean.Expr × Lean.Expr)) :
      m α := do
    match remaining with
    | [] => computation parameters others
    | field :: rest =>
      let projection ← Lean.Meta.mkProjection self field
      let fieldType ← Lean.Meta.inferType projection
      if (← Lean.Meta.whnfR fieldType).isSort then
        -- The type parameter takes the name that the theory gives it, or else that of its field.
        let name := (← (fieldNameOf structureName field : Lean.MetaM String)).toName
        Lean.Meta.withLocalDeclD name fieldType fun parameter ↦
          loop structureName self rest (parameters ++ [parameter]) others
            ((projection, parameter) :: replacements)
      else
        let replaced := fieldType.replace fun part ↦
          (replacements.find? fun (projected, _) ↦ projected == part).map Prod.snd
        if self.occurs replaced then
          monadLift (Lean.throwError
            (Refusal.render (.fieldDependsOnField (structureName ++ field))) : Lean.MetaM α)
        else
          loop structureName self rest parameters
            (others ++ [(field, ← normalizedOf rules replaced)]) replacements

/-- Runs a computation on the local that stands for the object of a type lambda and the object of a
functor on types at it, as {name}`normalizedOf` reads the object, given the type of the functor,
or refuses where the type is no type of a functor. -/
def lambdaObjectOf {m : Type → Type} [Monad m] [MonadControlT Lean.MetaM m]
    [MonadLiftT Lean.MetaM m] {α : Type} (rules : List Translator.Source.Lean.Rule)
    (functor functorType : Lean.Expr) (computation : Lean.Expr → Lean.Expr → m α) : m α := do
  -- The object takes the categories and the universes of the type of the functor as they stand,
  -- as the object of a functor takes them in the order the type of the functors does.
  let (.const _ levels, some source) := (functorType.getAppFn, functorType.getAppArgs[0]?)
    | monadLift (Lean.throwError (Refusal.render (.noFunctorType functorType)) : Lean.MetaM α)
  let objectConstant ← monadLift (structuralConstantOf rules .functorObject)
  Lean.Meta.withLocalDeclD `target source fun target ↦ do
    computation target (← (normalizedOf rules (Lean.mkAppN (.const objectConstant levels)
      (functorType.getAppArgs ++ #[functor, target])) : Lean.MetaM Lean.Expr))

/-- What a reading of a type knows beyond the type: the rules of the translator and the local that
stands for the object of a type lambda, where the type is one. -/
structure Reify.Context where
  /-- The rules of the translator. -/
  rules : List Translator.Source.Lean.Rule
  /-- The local that stands for the object of a type lambda. -/
  lambdaParameter : Option Lean.FVarId

mutual

/-- Tells whether a structure is a structure of data, one without type parameters whose every field
reads into a tree that takes a type of data, or refuses where the fuel runs out. -/
def isData (rules : List Translator.Source.Lean.Rule) : Nat → Lean.Name → Lean.MetaM Bool
  | 0, name => Lean.throwError (Refusal.render (.fuel (Lean.mkConst name)))
  | fuel + 1, name => do
    if typeParameterCount rules (← Lean.getConstInfo name).type > 0 then return false
    -- A structure whose field depends on the structure has no fields that a type of data
    -- describes.
    let fields ← try fieldTypesOf name #[] catch _ => return false
    fields.allM fun (_, fieldType) ↦ do
      let tree ← reify { rules, lambdaParameter := none } fuel fieldType
      return (tree.toDataType { rules, identity := none }).isOk

/-- Gives the tree of a type of the theory, in normal form, or refuses where the fuel runs out. -/
def reify (context : Reify.Context) : Nat → Lean.Expr → Lean.MetaM Tree
  | 0, type => Lean.throwError (Refusal.render (.fuel type))
  | fuel + 1, type => do
    let rules := context.rules
    match type with
    | .mdata _ inner => reify context fuel inner
    | .fvar identifier =>
      if context.lambdaParameter == some identifier then return .lambdaParameter type
      -- A parameter keeps its name as it stands, which a name of Lean would escape.
      return .parameter ((← identifier.getUserName).toString (escape := false)) type
    | .forallE name (.sort level) body .implicit =>
      Lean.Meta.withLocalDecl name .implicit (.sort level) fun parameter ↦ do
        return .generic name (← reify context fuel (body.instantiate1 parameter)) type
    | .forallE name domain body .default =>
      if body.hasLooseBVars then return .dependent name type
      let parameter := FunctionParameter.mk name (← reify context fuel domain) type
      -- A function type takes every parameter of the function types that it gives in one list.
      match ← reify context fuel body with
      | .function parameters result _ => return .function (parameter :: parameters) result type
      | result => return .function [parameter] result type
    | .forallE name .. => return .implicit name type
    | _ =>
      if let some (functor, object) ← parameterObjectOf rules type then
        return .object (← reify context fuel functor) (← reify context fuel object) type
      let environment ← Lean.getEnv
      let constant := fun (name : Lean.Name) (arguments : Array Lean.Expr) ↦ do
        unless Known.isKnown environment name do
          return Tree.constant name (← arguments.toList.mapM (reify context fuel)) type
        -- A declaration without arguments is the one form a type of data takes, so it alone tells
        -- whether it is a type of data: a structure of data or a refinement.
        let data ←
          if !arguments.isEmpty then pure false
          else if Lean.isStructure environment name then isData rules fuel name
          else pure (← refinementOf name).isSome
        return .declared name data
          (← (← declaredArgumentsOf name arguments.toList).mapM
            fun (argument, isConstructor) ↦
              return .mk (← reify context fuel argument) isConstructor)
          type
      match type.getAppArgs with
      | #[.sort _, _, domain, codomain] =>
        if isApplicationOf rules .hom type then
          return .morphism (← reify context fuel domain) (← reify context fuel codomain) type
      | #[domain, codomain] =>
        if isApplicationOf rules .typeHom type then
          return .morphism (← reify context fuel domain) (← reify context fuel codomain) type
      | _ => pure ()
      let .const name _ := type.getAppFn | return .other type
      if isApplicationOf rules .functorObject type || isApplicationOf rules .fromOpposite type then
        if let some record ← recordOf? rules type then
          return .record record.declaration
            (← record.fields.mapM fun (_, name, fieldType) ↦
              return .mk name (← reify context fuel fieldType))
            type
        let reduced ← reducedOf rules type
        if reduced == type then return ← constant name type.getAppArgs
        return ← reify context fuel reduced
      constant name type.getAppArgs

end

end Translator.Source.Lean
