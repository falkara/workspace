/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Declaration.Basic
public import Translator.Source.Lean.Reify.Kind

import Translator.Source.Lean.Reify.Instantiation

/-!
# Bundled

The module defines the reading of a bundled structure of the theory into the declarations of the
core: its type parameters, those of the declaration before those of the fields whose values are
types, its root, the label that it extends, its fields, and its constructor at the monad of the
computations, where its monad is a type parameter.

## Implementation Notes

A bundled structure that applies a structure that the theory labels extends the label at its
functors where every functor has a type lambda, so the reading of the extension is an attempt,
which a failure leaves out rather than refuses. Its root is the label itself, which needs no type
lambda, and a bundled structure whose structure no other declaration labels is its own root.
-/

public section

namespace Translator.Source.Lean

/-- Gives the first declaration that the reading knows that labels a structure, such as
{lit}`CategoryTheory.Endofunctor.Coalgebra` itself, where it is another than a given declaration. The
first is the same whatever labels a theory that comes after adds. -/
def labelOf? (name structureName : Lean.Name) : Lean.MetaM (Option Lean.Name) := do
  let environment ← Lean.getEnv
  return (((Known.knownOf environment).map (·.declaration)).find?
    (Export.labels environment · structureName)).filter (· != name)

/-- Gives the root of a bundled structure, whose primitive constructor builds every value of it: the
declaration that labels the structure that its value applies, other than the bundled structure
itself, such as {lit}`CategoryTheory.Endofunctor.Coalgebra` for a Mealy machine, and the bundled
structure itself where no other declaration labels the structure. -/
def rootOf (name : Lean.Name) : Lean.MetaM Lean.Name := do
  parametersOf (← rulesOf) (← Lean.getConstInfo name) fun _ _ value ↦ do
    let some value := value | return name
    let some structureName ← bundledOf value | return name
    return (← labelOf? name structureName).getD name

/-- Gives the tree of a functor on types at the position of a type lambda: a functor that is a
parameter, an object of a curried functor that the theory gives a counterpart, the functor of a type
constructor as the type constructor, and an application of a functor that the theory gives a
counterpart to its type arguments, or refuses where the fuel runs out. -/
def reifyFunctor (context : Reify.Context) : Nat → Lean.Expr → Lean.MetaM Tree
  | 0, functor => Lean.throwError (Refusal.render (.fuel functor))
  | fuel + 1, functor => do
    let environment ← Lean.getEnv
    let rules := context.rules
    match functor.getAppFn, functor.getAppArgs with
    | .fvar _, #[] => reify context fuel functor
    | .const name _, arguments =>
      if let #[_, _, _, _, curried, object] := arguments then
        if Rule.isStructural rules .functorObject name then
          let .const curriedName _ := curried.getAppFn | return .other functor
          unless Known.isKnown environment curriedName do
            return .constant curriedName [] functor
          -- An object of the opposite of the types is a type that the object of the opposite
          -- takes into the opposite.
          let object := match object with
            | .app (.app (.const toOpposite _) _) inner =>
              if Rule.isStructural rules .toOpposite toOpposite then inner else object
            | object => object
          return .declared curriedName false
            [.mk (← reify context fuel object) false] functor
      if Rule.isStructural rules .typeFunctor name then
        -- The functor of a type constructor takes the type lambda of the type constructor.
        let some constructor := arguments[0]? | return .other functor
        return ← reify context fuel constructor
      unless Known.isKnown environment name do
        return .constant name [] functor
      let typed ← (← typeArgumentsOf rules functor.getAppFn arguments.toList).mapM
        fun argument ↦ do
          let argumentType ← Lean.Meta.inferType argument
          if isFunctorType rules argumentType then
            return DeclaredArgument.mk (← reifyFunctor context fuel argument) true
          return .mk (← reify context fuel argument) (isTypeConstructorType argumentType)
      return .declared name false typed functor
    | _, _ => return .other functor

/-- Gives the declarations of the core that a bundled structure takes, given the evidence of it, or
refuses with the reason where it has none. -/
def readBundled (subject : Subject) (evidence : BundledEvidence) :
    Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun parameters _ _ value? ↦ do
    let name := subject.name
    let rules := subject.rules
    let context := subject.context
    let structureName := evidence.applied
    let some value := value? | Lean.throwError (Refusal.render (.valuelessType name))
    bundledFieldsOf rules value fun bundledParameters fields ↦ do
      -- The type parameters of the fields follow the parameters of the declaration, as an
      -- application of the declaration takes them.
      let ordered ← (parameters.toList ++ bundledParameters).mapM (typeParameterOf context)
      -- The constructor takes an instance of every functor without a default value, which the
      -- class of functors gives.
      if ordered.any (fun parameter ↦ parameter.kind == .functor && parameter.default.isNone) &&
          (← functorClassOf).isNone then
        Lean.throwError (Refusal.render (.noConstructorClass name))
      -- The root builds every value of the structure: the declaration that labels the structure,
      -- where another declaration labels it, and the structure itself otherwise.
      let label? ← labelOf? name structureName
      let root := (label?.map Core.Root.label).getD .own
      let fields ← subject.fieldsOf structureName fields
      -- A functor that a target names nowhere, such as the identity functor, leaves the fields
      -- of the structure unfolded, so the extension is an attempt, which a failure leaves out.
      let extended ← match label? with
        | some label => try
            let arguments ←
              (← typeArgumentsOf rules value.getAppFn value.getAppArgs.toList).mapM
              fun argument ↦ do
                let argumentType ← Lean.Meta.inferType argument
                if isFunctorType rules argumentType then
                  return DeclaredArgument.mk (← reifyFunctor context unfoldingDepth argument) true
                return .mk (← reify context (fuelOf argument) argument)
                  (isTypeConstructorType argumentType)
            let bundled ← bundledParameters.mapM fun parameter ↦ do
              return DeclaredArgument.mk (← reify context (fuelOf parameter) parameter) false
            pure (some (Tree.declared label false (arguments ++ bundled) value))
          catch _ => pure none
        | none => pure none
      -- A kind of system whose monad is a type parameter takes its constructor at the monad of
      -- Effect as well, with every type parameter but the monad, the monad, and the fields.
      let computationConstructor ←
        match ordered.find? (fun parameter ↦
            parameter.kind == .typeConstructor && parameter.default.isSome),
          ← effectLabelOf? rules with
        | some monad, some effect =>
          pure [Core.Declaration.computationConstructor name
            (ordered.filter (·.default.isNone)) monad.name effect fields]
        | _, _ => pure []
      return [.bundled name (← subject.comment) root ordered extended fields] ++
        computationConstructor

end Translator.Source.Lean
