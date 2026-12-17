/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Specification
public import Correctness.Target.JavaScript.Assumption
public import Correctness.Target.JavaScript.Runtime.Fiber

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Effect

The module defines the hypothesis under which the runtime Effect implements the operations of a
monad, and proves their assumptions under it: the host runs the model of the fiber of Effect, as the
functions {lit}`Effect.succeed`, {lit}`Effect.fail`, {lit}`Effect.map`, {lit}`Effect.flatMap`, and
{lit}`Effect.zipWith` give an effect whose node is the node that the model builds from their
arguments, and a value represents a computation where it is an effect that runs, in the model, as
the image of the computation by the specification of the runtime. The module proves that the
hypothesis holds of a host and a representation, so the theorems that rest on it are not vacuous.

## Implementation Notes

The hypothesis names the node of an effect by its value, which the model of JavaScript holds as a
value of the host that it does not look into, so the host alone tells which node an effect is.

The binary map of the runtime Effect takes the function of both parameters that the template
merges from the function of the theory, a function that gives a function, so its assumption rests
on the call of the merged function, which gives what the call of the function at the first value
gives at the second.

The host that satisfies the hypothesis gives an effect as an array of a number that tells its node
apart and the values of the node, which the model of JavaScript evaluates itself, and runs a
computation that reads one value and may fail with a value of JavaScript.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} (host : Host)

/-- The hypothesis of the runtime Effect on a host and a representation: the specification of the
runtime, the node of every effect, that the functions of Effect give the effects of the nodes that
the model builds, what represents an error, and that a value represents a computation where it is an
effect that runs as the image of the computation. -/
structure Hypothesis (representation : Representation interpretation) extends
    Specification interpretation where
  /-- The node of an effect, by its value. -/
  node? : Value → Option Fiber.Node
  /-- The success of a value is an effect whose node is the success. -/
  succeed (held : Value) : ∃ effect,
    Calls host (host.symbol (.effect "Effect" "succeed")) .undefined [held] effect ∧
      node? effect = some (Fiber.succeed held)
  /-- The failure of an error is an effect whose node is the failure. -/
  fail (held : Value) : ∃ effect,
    Calls host (host.symbol (.effect "Effect" "fail")) .undefined [held] effect ∧
      node? effect = some (Fiber.fail held)
  /-- The map of an effect by a function is an effect whose node is the map. -/
  map (self f : Value) : ∃ effect,
    Calls host (host.symbol (.effect "Effect" "map")) .undefined [self, f] effect ∧
      node? effect = some (Fiber.map self f)
  /-- The bind of an effect and a function is an effect whose node is the bind. -/
  flatMap (self f : Value) : ∃ effect,
    Calls host (host.symbol (.effect "Effect" "flatMap")) .undefined [self, f] effect ∧
      node? effect = some (Fiber.flatMap self f)
  /-- The binary map of two effects by a function is an effect whose node is the binary map. -/
  zipWith (self that f : Value) : ∃ effect,
    Calls host (host.symbol (.effect "Effect" "zipWith")) .undefined [self, that, f] effect ∧
      node? effect = some (Fiber.zipWith self that f)
  /-- What represents an error. -/
  error : Value → Error → Prop
  /-- A value represents a computation where it is an effect that runs as its image. -/
  monadic_iff {α : Type} (value : Value → α → Prop) (effect : Value)
    (c : interpretation.types.monad α) :
    representation.monadic value effect c ↔ Fiber.Agrees host node? error value effect (run c)
  /-- The image of the failure with an error that a value represents, where the computations of
  the interpretation fail, is the failure with an error that the value represents. -/
  run_throw {α : Type} {errorType : SemanticType}
    {failing : MonadExceptOf (errorType.Denotation interpretation.types) interpretation.types.monad}
    (failure : interpretation.failure = some ⟨errorType, failing⟩) {held : Value}
    {e : errorType.Denotation interpretation.types} :
    Represents host representation errorType held e →
      ∃ raised, run (α := α) (letI := failing; throw e) = throwThe Error raised ∧ error held raised

variable {host} {representation : Representation interpretation}

/-- The template of a function of both parameters takes, at an argument that it instantiates, an
arrow function that gives an arrow function, and gives the arrow function of both parameters. -/
theorem instantiate_uncurried {arguments : List JavaScript.Expression} {index : ℕ}
    {expression : JavaScript.Expression}
    (instantiated : JavaScript.Template.instantiate arguments (.uncurried index) = .ok expression) :
    ∃ first second outer inner body, arguments[index]? =
      some (.arrow [] [first] outer none (.expression (.arrow [] [second] inner none body))) ∧
      expression = .arrow [] [first, second] .inline none body := by
  simp only [JavaScript.Template.instantiate] at instantiated
  split at instantiated <;> cases instantiated
  exact ⟨_, _, _, _, _, ‹_›, rfl⟩

/-- A template of a call takes the call of the expressions that its callee and its arguments
take. -/
private theorem instantiate_call {arguments : List JavaScript.Expression}
    {callee : JavaScript.Template} {templates : List JavaScript.Template}
    {expression : JavaScript.Expression}
    (instantiated : JavaScript.Template.instantiate arguments (.call callee templates) =
      .ok expression) :
    ∃ function values, JavaScript.Template.instantiate arguments callee = .ok function ∧
      JavaScript.Template.instantiate.instantiateAll arguments templates = .ok values ∧
      expression = .call function values := by
  simp only [JavaScript.Template.instantiate] at instantiated
  cases calleeOf : JavaScript.Template.instantiate arguments callee <;>
    cases valuesOf : JavaScript.Template.instantiate.instantiateAll arguments templates <;>
    simp [calleeOf, valuesOf, bind, Except.bind, pure, Except.pure] at instantiated
  exact ⟨_, _, rfl, rfl, instantiated.symm⟩

/-- Templates in order take the expression of the first and the expressions of the rest. -/
private theorem instantiateAll_cons {arguments : List JavaScript.Expression}
    {template : JavaScript.Template} {templates : List JavaScript.Template}
    {expressions : List JavaScript.Expression}
    (instantiated : JavaScript.Template.instantiate.instantiateAll arguments
      (template :: templates) = .ok expressions) :
    ∃ expression rest, JavaScript.Template.instantiate arguments template = .ok expression ∧
      JavaScript.Template.instantiate.instantiateAll arguments templates = .ok rest ∧
      expressions = expression :: rest := by
  simp only [JavaScript.Template.instantiate.instantiateAll] at instantiated
  cases firstOf : JavaScript.Template.instantiate arguments template <;>
    cases restOf : JavaScript.Template.instantiate.instantiateAll arguments templates <;>
    simp [firstOf, restOf, bind, Except.bind, pure, Except.pure] at instantiated
  exact ⟨_, _, rfl, rfl, instantiated.symm⟩

/-- The call of the arrow function of both parameters of an arrow function that gives an arrow
function gives what the call of the arrow function that the first call gives gives. -/
theorem calls_uncurried {environment : Environment} {first second : JavaScript.Parameter}
    {inner : JavaScript.Layout} {body : JavaScript.Body} {held other middle result : Value}
    (firstCalls : Calls host
      (.closure environment [first] (.expression (.arrow [] [second] inner none body)))
      .undefined [held] middle)
    (secondCalls : Calls host middle .undefined [other] result) :
    Calls host (.closure environment [first, second] body) .undefined [held, other] result := by
  cases firstCalls with
  | host notClosure _ => exact absurd rfl (notClosure _ _ _)
  | closure firstBinds firstGives =>
    cases firstGives with
    | expression evaluated =>
      cases evaluated
      cases secondCalls with
      | host notClosure _ => exact absurd rfl (notClosure _ _ _)
      | closure secondBinds secondGives =>
        cases first
        cases second
        simp only [bindParameters?, Option.bind_eq_bind, Option.pure_def, Option.bind_some,
          List.nil_append, List.headD_cons] at firstBinds secondBinds
        obtain ⟨_, firstBound, ⟨⟩⟩ := Option.bind_eq_some_iff.mp firstBinds
        obtain ⟨_, secondBound, ⟨⟩⟩ := Option.bind_eq_some_iff.mp secondBinds
        rw [← List.append_assoc] at secondGives
        exact .closure (by simp [bindParameters?, firstBound, secondBound]) secondGives

/-- The rule of the value of a computation writes {lit}`Effect.succeed`, so its assumption holds
where the host runs the model of the fiber. -/
theorem assumption_monadPure (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadPure := by
  intro item environment value x expression ⟨held, evaluated, represents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule,
    Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.succeed held
  refine ⟨effect, .call (by simp) (by simp) .symbol (.cons evaluated .nil) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; pure x)).mpr ?_
  rw [hypothesis.run_pure]
  exact Fiber.agrees_succeed found represents

/-- The rule of the failure of a computation writes {lit}`Effect.fail`, so its assumption holds
where the host runs the model of the fiber. -/
theorem assumption_computationFail (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .computationFail := by
  intro errorType failing failure item environment error e expression
    ⟨held, evaluated, represents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule,
    Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.fail held
  refine ⟨effect, .call (by simp) (by simp) .symbol (.cons evaluated .nil) calls, ?_⟩
  obtain ⟨raised, thrown, raisedRepresents⟩ :=
    hypothesis.run_throw (α := item.Denotation interpretation.types) failure represents
  refine (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    (letI := failing; throw e)).mpr ?_
  rw [thrown]
  exact Fiber.agrees_fail found raisedRepresents

/-- The rule of the map of a computation by a function writes {lit}`Effect.map`, so its assumption
holds where the host runs the model of the fiber. -/
theorem assumption_monadMap (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadMap := by
  intro domain codomain environment function computation f c expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule,
    Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.map second first
  refine ⟨effect, .call (by simp) (by simp) .symbol
    (.cons secondEvaluates (.cons firstEvaluates .nil)) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := codomain.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; f <$> c)).mpr ?_
  rw [hypothesis.run_map (α := domain.Denotation interpretation.types)
    (β := codomain.Denotation interpretation.types) f c]
  exact Fiber.agrees_map found
    ((hypothesis.monadic_iff (α := domain.Denotation interpretation.types) _ _ c).mp
      secondRepresents)
    fun held a represents ↦ firstRepresents .undefined held a [] represents

/-- The rule of the bind of a computation and a function writes {lit}`Effect.flatMap`, so its
assumption holds where the host runs the model of the fiber. -/
theorem assumption_monadBind (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadBind := by
  intro domain codomain environment computation function c f expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule,
    Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.flatMap first second
  refine ⟨effect, .call (by simp) (by simp) .symbol
    (.cons firstEvaluates (.cons secondEvaluates .nil)) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := codomain.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; c >>= f)).mpr ?_
  rw [hypothesis.run_bind (α := domain.Denotation interpretation.types)
    (β := codomain.Denotation interpretation.types) c f]
  exact Fiber.agrees_flatMap found
    ((hypothesis.monadic_iff (α := domain.Denotation interpretation.types) _ _ c).mp
      firstRepresents)
    fun held a represents ↦ by
      obtain ⟨next, nextCalls, nextRepresents⟩ :=
        secondRepresents .undefined held a [] represents
      exact ⟨next, nextCalls, (hypothesis.monadic_iff
        (α := codomain.Denotation interpretation.types) _ _ (f a)).mp nextRepresents⟩

/-- The rule of the binary map of two computations by a function writes {lit}`Effect.zipWith` with
the function of both parameters, so its assumption holds where the host runs the model of the
fiber. -/
theorem assumption_monadMap₂ (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadMap₂ := by
  intro firstType secondType codomain environment function left right f x y expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨third, thirdEvaluates, thirdRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Translator.Target.JavaScript.Effect.rule,
    Realization.implemented.injEq] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  obtain ⟨callee, all, calleeOf, allOf, rfl⟩ := instantiate_call instantiated
  cases calleeOf
  obtain ⟨leftExpression, rest, leftOf, restOf, rfl⟩ := instantiateAll_cons allOf
  obtain ⟨rightExpression, last, rightOf, lastOf, rfl⟩ := instantiateAll_cons restOf
  obtain ⟨mergedExpression, empty, merged, emptyOf, rfl⟩ := instantiateAll_cons lastOf
  cases leftOf
  cases rightOf
  cases emptyOf
  obtain ⟨firstParameter, secondParameter, outer, inner, body, found, rfl⟩ :=
    instantiate_uncurried merged
  cases found
  cases firstEvaluates
  obtain ⟨effect, calls, effectFound⟩ := hypothesis.zipWith second third
    (.closure environment [firstParameter, secondParameter] body)
  refine ⟨effect, .call (by simp) (by simp) .symbol
    (.cons secondEvaluates (.cons thirdEvaluates (.cons .arrow .nil))) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := codomain.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; Applicative.map₂ f x y)).mpr ?_
  rw [hypothesis.run_map₂ (α := firstType.Denotation interpretation.types)
    (β := secondType.Denotation interpretation.types)
    (γ := codomain.Denotation interpretation.types) f x y]
  exact Fiber.agrees_zipWith effectFound
    ((hypothesis.monadic_iff (α := firstType.Denotation interpretation.types) _ _ x).mp
      secondRepresents)
    ((hypothesis.monadic_iff (α := secondType.Denotation interpretation.types) _ _ y).mp
      thirdRepresents)
    fun held a other b heldRepresents otherRepresents ↦ by
      obtain ⟨middle, middleCalls, middleRepresents⟩ :=
        firstRepresents .undefined held a [] heldRepresents
      obtain ⟨mapped, mappedCalls, mappedRepresents⟩ :=
        middleRepresents .undefined other b [] otherRepresents
      exact ⟨mapped, calls_uncurried middleCalls mappedCalls, mappedRepresents⟩

end Translator.Correctness.Target.JavaScript.Runtime.Effect
