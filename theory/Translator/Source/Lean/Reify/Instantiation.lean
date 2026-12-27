/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Core.Term
public import Translator.Source.Lean.Rule

import Lean.Meta.AppBuilder
import Lean.Meta.Transform
import Lean.Structure
import Translator.Core.Carrier
import Translator.Source.Lean.Reify.Basic

/-!
# Instantiation

The module defines the reading of the types that an application takes: the arguments of an
application at the type parameters of its function, and the types that an application of a function
of the theory takes, by the names that the declaration of the function gives them, with the places
in the application that hold them.
-/

public section

namespace Translator.Source.Lean

/-- Gives the arguments of an application at the type parameters of its function, the binders over
a type or over a functor on types, leaving out every category and its instance, such as {lit}`F`
and {lit}`G` of {lit}`Functor.comp (Type u) _ (Type u) _ (Type u) _ F G`. -/
def typeArgumentsOf (rules : List Translator.Source.Lean.Rule) (function : Lean.Expr)
    (arguments : List Lean.Expr) : Lean.MetaM (List Lean.Expr) := do
  loop (← Lean.Meta.inferType function) arguments
where
  /-- Takes the binders of the type of the function and the arguments one at a time. -/
  loop (type : Lean.Expr) : List Lean.Expr → Lean.MetaM (List Lean.Expr)
    | [] => return []
    | argument :: rest => do
      let .forallE _ domain body binderInfo ← Lean.Meta.whnf type | return []
      let next := body.instantiate1 argument
      -- A category is a binder over a type that the next binder, an instance of the class of the
      -- categories, takes.
      let isCategory := domain.isSort && match next with
        | .forallE _ (.app (.const categoryClass _) category) _ .instImplicit =>
          Rule.isStructural rules .category categoryClass && category == argument
        | _ => false
      let kept ← loop next rest
      return if !isCategory && binderInfo != .instImplicit && isParameterType rules domain then
          argument :: kept
        else kept

/-- Gives where an application of a function of the theory holds every type that the function
takes, by the name that the declaration of the function gives it: the argument at every type
parameter over a type, named as the command {lit}`export_api` names the parameter or else as
its binder, and the carrier of the argument at every bundled parameter, the field of the structure
whose value is a type, named as the reading of a function names the type parameter of the field. A
type parameter over a functor or over a type constructor takes no type, as the monad of the
computations stands for it, and neither does a category nor an instance of a class. -/
def instantiationSchemeOf (rules : List Translator.Source.Lean.Rule) (declaration : Lean.Name) :
    Lean.MetaM (List (String × Core.InstantiationSource)) := do
  let environment ← Lean.getEnv
  Lean.Meta.forallTelescope (← Lean.getConstInfo declaration).type fun binders _ ↦ do
    let indexed := binders.toList.zipIdx
    let typeParameters ← indexed.filterMapM fun (binder, index) ↦ do
      let binderDeclaration ← binder.fvarId!.getDecl
      let domain := binderDeclaration.type
      -- A category is a binder over a type that the next binder, an instance of the class of the
      -- categories, takes.
      let isCategory ← match binders[index + 1]? with
        | some next => do
          let nextLocal ← next.fvarId!.getDecl
          pure (domain.isSort && nextLocal.binderInfo == .instImplicit &&
            match nextLocal.type with
            | .app (.const categoryClass _) category =>
              Rule.isStructural rules .category categoryClass && category == binder
            | _ => false)
        | none => pure false
      return if !isCategory && binderDeclaration.binderInfo != .instImplicit && domain.isSort &&
          isParameterType rules domain then
          some ((Export.nameOf? environment declaration binderDeclaration.userName).getD
            binderDeclaration.userName.toString, Core.InstantiationSource.argument index)
        else none
    let bundled ← indexed.filterMapM fun (binder, index) ↦ do
      -- A kind of system names the structure through its abbreviation, which the check unfolds.
      let some structureName ← bundledOf (← Lean.Meta.whnfR (← Lean.Meta.inferType binder))
        | return none
      let fields ← (Lean.getStructureFields environment structureName).toList.zipIdx.filterM
        fun (field, _) ↦ do
          return (← Lean.Meta.whnfR (← Lean.Meta.inferType
            (← Lean.Meta.mkProjection binder field))).isSort
      return some (binder, index, structureName, fields)
    let several := bundled.length > 1
    let carriers ← bundled.flatMapM fun (binder, index, structureName, fields) ↦ do
      let binderName ← binderNameOf binder
      fields.mapM fun (field, fieldIndex) ↦ do
        let fieldName ← fieldNameOf structureName field
        let name := if several then s!"{binderName.capitalize}{fieldName}" else fieldName
        return (name, Core.InstantiationSource.carrier index structureName fieldIndex)
    return typeParameters ++ carriers

/-- Gives the type that an application holds where a source names it: the argument at its index,
or the carrier of the argument at its index as {name}`Core.reducedCarrierOf` reduces it, such as
{lit}`first.V × second.V` for the carrier of two machines in series, or none where the application
takes no argument at the index. -/
def instantiationTypeAt (arguments : List Lean.Expr) :
    Core.InstantiationSource → Lean.MetaM (Option Lean.Expr)
  | .argument index => return arguments[index]?
  | .carrier index structureName field => do
    let some argument := arguments[index]? | return none
    -- A local that a binding binds stands for its value, which the definitions build.
    let argument ← Lean.Meta.zetaReduce argument
    return some (Core.reducedCarrierOf (← Lean.getEnv) (fuelOf argument + unfoldingDepth)
      (.proj structureName field argument))

/-- Gives the types that an application of a function of the theory takes, by the names that the
declaration of the function gives them, as {name}`instantiationSchemeOf` places them. -/
def instantiationOf (rules : List Translator.Source.Lean.Rule) (function : Lean.Expr)
    (arguments : List Lean.Expr) : Lean.MetaM (List (String × Lean.Expr)) := do
  (← instantiationSchemeOf rules function.getAppFn.constName).filterMapM fun (name, source) ↦ do
    return (← instantiationTypeAt arguments source).map (name, ·)

end Translator.Source.Lean
