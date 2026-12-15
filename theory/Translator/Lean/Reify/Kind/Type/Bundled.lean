/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Lean.Reify.Declaration.Basic
public import Translator.Lean.Reify.Kind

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
lambda, and a bundled structure whose structure no other declaration labels is its own root, which
takes the comments of a primitive constructor and of a guard.
-/

public section

namespace Translator.Lean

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
      -- where another declaration labels it, whose primitive constructor lends the structure its
      -- comment with the citation of the structure, and the structure itself otherwise, which
      -- takes the primitive constructor and the guard.
      let label? ← labelOf? name structureName
      let root ← match label? with
        | some label => do
          let primitive ← subject.derived .primitiveConstructor
          pure (Core.Root.label label
            { primitive with addresses := (← subject.comment).addresses })
        | none =>
          pure (.own (← subject.derived .primitiveConstructor) (← subject.derived .guard))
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
            (← subject.derived .effectConstructor)
            (ordered.filter (·.default.isNone)) monad.name effect fields]
        | _, _ => pure []
      return [.bundled name (← subject.comment) (← subject.derived .constructor) root ordered
        extended fields] ++ computationConstructor

end Translator.Lean
