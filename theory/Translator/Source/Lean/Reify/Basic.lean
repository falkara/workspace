/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Source.Lean.Rule
public import Translator.Source.Lean.Source

import Lean.Meta.AppBuilder
import Lean.Structure
import Translator.Source.Lean.Known

/-!
# Basic

The module defines what every reading of the theory shares: its fuel, the rules of the translator
that the environment records, the shapes of the types that a declaration binds, the objects of
functors and type constructors that are parameters, the type parameters of a declaration, the
declarations that label the identity functor and the monad of Effect, and the names of binders and
fields.

## Implementation Notes

The reading names no constant of Lean that the theory builds on, such as the functors of Mathlib,
but takes them by the structural parts and the formers that the rules of the translator give them,
so the rules of {lit}`Translation.Rules`, which resolve every constant when the theory compiles,
are the one list of the constants that the translator knows. The reading takes the rules as an
argument, as it reads them from the environment once rather than at every node.

Every reading takes fuel, a step for every node and every unfolding, the depth of the expression
and a fixed number of unfoldings, and refuses where it runs out, so it ends on every expression.
-/

public section

namespace Translator.Source.Lean

/-- The number of unfoldings that a reading takes beyond the depth of its expression. -/
def unfoldingDepth : Nat := 256

/-- Gives the fuel of a reading of an expression: a step for every level of its depth and the
unfoldings of {name}`unfoldingDepth`. -/
def fuelOf (expression : Lean.Expr) : Nat :=
  expression.approxDepth.toNat + unfoldingDepth

/-- Gives the rules of the translator that the environment of the reading records. -/
def rulesOf : Lean.MetaM (List Translator.Source.Lean.Rule) := do
  return Rule.rulesOf (← Lean.getEnv)

/-- Gives the constant that the rules give a structural part, or refuses where they give none. -/
def structuralConstantOf (rules : List Translator.Source.Lean.Rule) (part : Core.Structural) :
    Lean.MetaM Lean.Name := do
  let some constant := (Rule.constantsOf rules (.structural part)).head?
    | Lean.throwError (Refusal.render (.missingRule part.word))
  return constant

/-- Tells whether an expression is an application of a constant that the rules give a structural
part. -/
def isApplicationOf (rules : List Translator.Source.Lean.Rule) (part : Core.Structural)
    (expression : Lean.Expr) : Bool :=
  match expression.getAppFn with
  | .const name _ => Rule.isStructural rules part name
  | _ => false

/-- Tells whether a type of the theory is the type of a functor on types, such as
{lit}`Type u ⥤ Type u`. -/
def isFunctorType (rules : List Translator.Source.Lean.Rule) (type : Lean.Expr) : Bool :=
  match type.getAppFn, type.getAppArgs with
  | .const name _, #[.sort _, _, .sort _, _] => Rule.isStructural rules .functor name
  | _, _ => false

/-- Tells whether a type of the theory is the type of a type constructor, a function from types to
types, such as {lit}`Type u → Type u` of a monad. -/
def isTypeConstructorType (type : Lean.Expr) : Bool :=
  match type.cleanupAnnotations with
  | .forallE _ (.sort _) (.sort _) _ => true
  | _ => false

/-- Tells whether a binder of the theory binds a type parameter: a binder over a type, over a
functor on types, or over a type constructor, with or without a default value. -/
def isParameterType (rules : List Translator.Source.Lean.Rule) (type : Lean.Expr) : Bool :=
  let type := type.cleanupAnnotations
  type.isSort || isFunctorType rules type || isTypeConstructorType type

/-- Gives the number of type parameters of a declaration, the leading binders of its type over a
type, over a functor on types, or over a type constructor. -/
def typeParameterCount (rules : List Translator.Source.Lean.Rule) : Lean.Expr → Nat
  | .forallE _ domain body _ =>
    if isParameterType rules domain then typeParameterCount rules body + 1 else 0
  | _ => 0

/-- Gives the functor and the object of an object {lit}`F.obj X` of a functor {lit}`F` that is a
parameter, which no reduction resolves, or of an application {lit}`m X` of a type constructor
{lit}`m` that is a parameter, where the type is one. -/
def parameterObjectOf (rules : List Translator.Source.Lean.Rule) (type : Lean.Expr) :
    Lean.MetaM (Option (Lean.Expr × Lean.Expr)) := do
  if let #[_, _, _, _, .fvar functor, object] := type.getAppArgs then
    if isApplicationOf rules .functorObject type then return some (.fvar functor, object)
  -- A parameter applied to a type is an object only where the parameter is a type constructor, as
  -- a function that a binder holds applies to values.
  if let .app (.fvar constructor) object := type then
    if isTypeConstructorType (← constructor.getType) then return some (.fvar constructor, object)
  return none

/-- Runs a computation on the type parameters of a declaration, the leading binders of its type over
a type, over a functor on types, or over a type constructor, named as the command
{lit}`export_api` names them or else as their binders, leaving out every instance of a class
on a parameter, such as {lit}`Monad m`, which constrains the parameter and is no parameter of its
own, with the rest of its type and its value applied to the parameters, where it has a value, the
declaration itself for a declaration of Mathlib that a library exports, and with every category
that is a parameter, a binder over a type followed by an instance of the class of the categories on
it, taken as the category of types, the one category of a target, or refuses where the category of
types does not fit. -/
def parametersOf {m : Type → Type} [Monad m] [MonadControlT Lean.MetaM m]
    [MonadLiftT Lean.MetaM m] {α : Type} (rules : List Translator.Source.Lean.Rule)
    (information : Lean.ConstantInfo)
    (computation : Array Lean.Expr → Lean.Expr → Option Lean.Expr → m α) : m α := do
  -- The universes of the declaration stay open, so that the category of types fixes them.
  let levels ← monadLift (information.levelParams.mapM fun _ ↦ Lean.Meta.mkFreshLevelMVar :
    Lean.MetaM (List Lean.Level))
  let environment ← monadLift (Lean.getEnv : Lean.MetaM Lean.Environment)
  -- A declaration of Mathlib that a library exports takes itself as its value.
  let value := if Source.isAdopted environment information.name then
      some (Lean.mkConst information.name levels)
    else information.value?.map (·.instantiateLevelParams information.levelParams levels)
  loop information.name information.type.getForallArity
    (information.instantiateTypeLevelParams levels) value #[]
where
  /-- Takes the leading binders of the type one at a time, a category and its instance together,
  with at most as many steps as the type has binders. -/
  loop (declaration : Lean.Name) (remaining : Nat) (type : Lean.Expr) (value : Option Lean.Expr)
      (parameters : Array Lean.Expr) : m α := do
    let finish : m α := do
      computation parameters (← monadLift (Lean.instantiateMVars type : Lean.MetaM Lean.Expr))
        (← monadLift (value.mapM fun value ↦ Lean.instantiateMVars value.headBeta :
          Lean.MetaM (Option Lean.Expr)))
    let remaining + 1 := remaining | finish
    let .forallE name domain body binderInfo := type | finish
    if let .forallE _ categoryClass@(.app (.const categoryName _) (.bvar 0)) rest
        .instImplicit := body then
      if domain.isSort && Rule.isStructural rules .category categoryName then
        -- The category of types takes its instance of Mathlib, whose type the instance of the
        -- declaration unifies with.
        let (category, types) ← monadLift (do
          let level ← Lean.Meta.mkFreshLevelMVar
          let category := Lean.mkSort (.succ level)
          let types := Lean.mkConst (← structuralConstantOf rules .types) [level]
          unless ← Lean.Meta.isDefEq (← Lean.Meta.inferType types)
              (categoryClass.instantiate1 category) do
            Lean.throwError (Refusal.render (.foreignCategory type))
          return (category, types) : Lean.MetaM (Lean.Expr × Lean.Expr))
        return ← loop declaration remaining (rest.instantiateRev #[category, types])
          (value.map (Lean.mkApp2 · category types)) parameters
    -- An instance of a class on a type parameter, such as `Monad m`, constrains the parameter and
    -- is no parameter of its own, as a target takes the class by its instances.
    if binderInfo == .instImplicit &&
        parameters.any fun parameter ↦ parameter.occurs domain then
      return ← Lean.Meta.withLocalDecl name binderInfo domain fun constraint ↦
        loop declaration remaining (body.instantiate1 constraint)
          (value.map (Lean.mkApp · constraint)) parameters
    -- A type constructor that the value gives without binding its argument, such as
    -- `ReaderT R (Except E)`, is the value itself, whose argument is no parameter.
    if domain.isSort && isTypeConstructorType type &&
        value.any fun value ↦ !value.headBeta.isLambda then
      return ← finish
    if isParameterType rules domain then
      let environment ← monadLift (Lean.getEnv : Lean.MetaM Lean.Environment)
      let parameterName := match Export.nameOf? environment declaration name with
        | some parameterName => parameterName.toName
        | none => name
      -- The parameter keeps the default value that its type annotates, which a target gives the
      -- parameter as well.
      Lean.Meta.withLocalDecl parameterName binderInfo domain fun parameter ↦
        loop declaration remaining (body.instantiate1 parameter)
          (value.map (Lean.mkApp · parameter)) (parameters.push parameter)
    else finish

/-- Gives the declaration that labels the identity functor of Mathlib, the functor of the identity
monad {name}`Id`, where the theory gives one a counterpart. -/
def identityLabelOf? (environment : Lean.Environment) (rules : List Translator.Source.Lean.Rule) :
    Option Lean.Name :=
  (Rule.constantsOf rules (.structural .identityFunctor)).head?.bind fun identity ↦
    (Known.knownOf environment).findSome? fun declared ↦
      if Export.labels environment declared.declaration identity then
        some declared.declaration
      else none

/-- Gives the declaration of the theory that states the monad of Effect, a type constructor of its
failures and its requirements whose value applies the former of the computations that read
requirements to the requirements and to the former of the results that may fail at the failures,
such as {lit}`EffectFunctor E R := ReaderT R (Except E)`, where the theory gives one a
counterpart. -/
def effectLabelOf? (rules : List Translator.Source.Lean.Rule) : Lean.MetaM (Option Lean.Name) := do
  let environment ← Lean.getEnv
  (Known.knownOf environment).findSomeM? fun declared ↦ do
    let some value := (environment.find? declared.declaration).bind (·.value?) | return none
    Lean.Meta.lambdaTelescope value fun binders body ↦ do
      let #[failure, requirements] := binders | return none
      let .app (.app (.const reader _) read) (.app (.const except _) failed) := body
        | return none
      return if Rule.formerOf? rules reader == some .reader &&
          Rule.formerOf? rules except == some .except && read == requirements &&
          failed == failure then some declared.declaration else none

/-- Gives the name of a binder that a telescope opens as a free variable, or refuses where the
expression is no free variable. -/
def binderNameOf (binder : Lean.Expr) : Lean.MetaM String := do
  let .fvar binderId := binder | Lean.throwError (Refusal.render (.noBinder binder))
  return (← binderId.getUserName).toString

/-- Gives the default value of a type parameter, which the type of its binder annotates, such as
{name}`Id` for {lit}`(m : Type u → Type u := Id)`, where the parameter takes one. -/
def defaultOf? (parameter : Lean.Expr) : Lean.MetaM (Option Lean.Expr) := do
  return (← Lean.Meta.inferType parameter).getOptParamDefault?

/-- Gives the name that a field of a structure takes in the core, as
{name}`Source.fieldNameOf` gives it. -/
def fieldNameOf {m : Type → Type} [Monad m] [Lean.MonadEnv m] (structureName field : Lean.Name) :
    m String := do
  return Source.fieldNameOf (← Lean.getEnv) structureName field

/-- Gives the structure that a type of the theory applies, where the type is a bundled structure,
one with a field whose value is a type, such as {lit}`Endofunctor.Coalgebra (𝟭 (Type u))` with its
state space {lit}`V`. -/
def bundledOf (type : Lean.Expr) : Lean.MetaM (Option Lean.Name) := do
  let .const structureName _ := type.getAppFn | return none
  unless Lean.isStructure (← Lean.getEnv) structureName do return none
  Lean.Meta.withLocalDeclD `self type fun self ↦ do
    let bundled ← (Lean.getStructureFields (← Lean.getEnv) structureName).anyM fun field ↦ do
      let fieldType ← Lean.Meta.inferType (← Lean.Meta.mkProjection self field)
      return (← Lean.Meta.whnfR fieldType).isSort
    return if bundled then some structureName else none

end Translator.Source.Lean
