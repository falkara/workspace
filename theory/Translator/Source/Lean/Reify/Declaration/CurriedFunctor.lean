/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Declaration.Basic

import Translator.Source.Lean.Reify.Kind

/-!
# Curried Functor

The module defines the reading of a curried functor of the theory into the declarations of the
core: its type lambda, by its type parameters, the type parameter of its object, the tree of its
object, and the record of the structure that the object gives, and the instance of the class of
functors that it takes.
-/

public section

namespace Translator.Source.Lean

/-- Runs a computation on the object of a curried functor at a type parameter, the functor on types
that the curried functor gives, with the parameter named as the command {lit}`export_api` of
the declaration names it or else as the definition of the curried functor names its object, and
with the parameter taken by {lit}`Opposite.op` where the curried functor maps the opposite of the
types, given the declaration and the type of the curried functor, or refuses where the definition
names no object. -/
def curriedObjectOf {m : Type → Type} [Monad m] [MonadControlT Lean.MetaM m]
    [MonadLiftT Lean.MetaM m] {α : Type} (rules : List Translator.Source.Lean.Rule)
    (declaration : Lean.Name) (functor functorType : Lean.Expr)
    (computation : Lean.Expr → Lean.Expr → m α) : m α := do
  let (.const _ levels, some source) := (functorType.getAppFn, functorType.getAppArgs[0]?)
    | monadLift (Lean.throwError (Refusal.render (.noFunctorType functorType)) : Lean.MetaM α)
  let objectConstant ← monadLift (structuralConstantOf rules .functorObject)
  let object := Lean.mkAppN (.const objectConstant levels) (functorType.getAppArgs ++ #[functor])
  -- The definition gives the object as a function, whose binder names the object.
  let .lam binder .. ← monadLift (Lean.Meta.whnfD object : Lean.MetaM Lean.Expr)
    | monadLift (Lean.throwError (Refusal.render (.noObject functor)) : Lean.MetaM α)
  let environment ← monadLift (Lean.getEnv : Lean.MetaM Lean.Environment)
  let name := match Export.nameOf? environment declaration binder with
    | some parameter => parameter.toName
    | none => binder
  -- An object of the opposite of the types is a type, which the object of the opposite that it
  -- gives takes into the opposite.
  match source with
  | .app (.const opposite oppositeLevels) type =>
    if Rule.isStructural rules .opposite opposite then
      let toOpposite ← monadLift (structuralConstantOf rules .toOpposite)
      Lean.Meta.withLocalDeclD name type fun parameter ↦
        computation parameter
          (Lean.mkApp object (Lean.mkApp2 (.const toOpposite oppositeLevels) type parameter))
    else
      Lean.Meta.withLocalDeclD name source fun parameter ↦
        computation parameter (Lean.mkApp object parameter)
  | _ =>
    Lean.Meta.withLocalDeclD name source fun parameter ↦
      computation parameter (Lean.mkApp object parameter)

/-- Gives the record of the structure that the object of a curried functor gives, where the
declaration of the functor names its fields and the command {lit}`export_api` gives the
structure a clause, with the name of the clause, its documentation, a type parameter for every
argument of the structure, named after the field whose type it is, its fields, and the trees of its
arguments, or refuses with the reason where a field takes no argument of the structure as its type
or a comment is missing. -/
def curriedRecordOf (context : Reify.Context) (name : Lean.Name) (object : Lean.Expr) :
    Lean.MetaM (Option (Core.Record Tree)) := do
  let environment ← Lean.getEnv
  let some record ← recordOf? context.rules object | return none
  let structureName := record.structureName
  let declaration := record.declaration
  let some clause := Export.clauseOf? environment declaration structureName
    | return none
  -- Every argument of the structure takes the name of the field whose type it is.
  let parameterNames := record.arguments.toList.map fun argument ↦
    (record.fields.find? (·.2.2 == argument)).map (·.2.1.capitalize)
  unless parameterNames.all Option.isSome do
    Lean.throwError (Refusal.render (.unnamedFieldType name structureName))
  let fields ← record.fields.mapM fun (field, fieldName, fieldType) ↦ do
    let some comment := (Export.clauseOf? environment declaration field).bind (·.comment)
      | Lean.throwError (Refusal.render (.noClauseFieldComment field structureName declaration))
    let documentation := Source.documentationOf environment comment (structureName ++ field)
    let parameter := (record.arguments.toList.zip parameterNames).findSome? fun
      (argument, parameterName) ↦ if argument == fieldType then parameterName else none
    return (fieldName, documentation, parameter.getD "")
  let some comment := clause.comment
    | Lean.throwError (Refusal.render (.noClauseComment structureName declaration))
  let documentation := Source.documentationOf environment comment structureName
  let arguments ← record.arguments.toList.mapM fun argument ↦
    reify context (fuelOf argument) argument
  return some {
    name := clause.name
    documentation
    parameters := parameterNames.filterMap id
    fields
    arguments }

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

end Translator.Source.Lean
