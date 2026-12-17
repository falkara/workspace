/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Specification
public import Correctness.Target.JavaScript.Assumption

import all Translator.Target.JavaScript.Runtime.Plain
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Plain

The module defines the hypothesis under which the runtime of plain objects implements the
operations of a monad, and proves their assumptions under it: the computations of the
interpretation run in the monad that reads an environment and may fail by a morphism of monads, and
a value represents a computation where, called with a value that represents an environment, it
gives the object of the outcome of the run of the computation in the environment.

## Implementation Notes

The hypothesis speaks of the representation alone and of no value of the host, as a computation of
the runtime is an arrow function and its outcome a literal object, both of which the model of
JavaScript evaluates itself.

An outcome is an object whose property {lit}`_tag` tells a success from a failure, and which may
hold further properties, as a computation that a program of the runtime writes by hand may give
one.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} (host : Host)

/-- Tells whether a value of JavaScript is the object of an outcome of a computation: the object of
the success of a value that a value of JavaScript represents, or of the failure of an error that a
value of JavaScript represents. -/
def Outcome {Error α : Type} (error : Value → Error → Prop) (value : Value → α → Prop)
    (outcome : Value) : Except Error α → Prop
  | .ok a => ∃ properties, outcome = .object properties ∧
    properties.lookup "_tag" = some (.string "Success") ∧
    ∃ held, properties.lookup "value" = some held ∧ value held a
  | .error e => ∃ properties, outcome = .object properties ∧
    properties.lookup "_tag" = some (.string "Failure") ∧
    ∃ held, properties.lookup "error" = some held ∧ error held e

/-- Tells whether a value of JavaScript runs a computation that reads an environment and may fail:
called with any value of {lit}`this`, a value that represents an environment, and any further
arguments, it gives the object of the outcome of the computation in the environment. -/
def Runs {Environment Error α : Type} (environment : Value → Environment → Prop)
    (error : Value → Error → Prop) (value : Value → α → Prop) (computation : Value)
    (c : ReaderT Environment (Except Error) α) : Prop :=
  ∀ this argument r rest, environment argument r →
    ∃ outcome, Calls host computation this (argument :: rest) outcome ∧
      Outcome error value outcome (c r)

/-- The hypothesis of the runtime of plain objects on a representation: the specification of the
runtime, what represents an environment and an error, and that a value represents a computation
where it runs the image of the computation. -/
structure Hypothesis (representation : Representation interpretation) extends
    Specification interpretation where
  /-- What represents an environment. -/
  environment : Value → Environment → Prop
  /-- What represents an error. -/
  error : Value → Error → Prop
  /-- A value represents a computation where it runs its image. -/
  monadic_iff {α : Type} (value : Value → α → Prop) (computation : Value)
    (c : interpretation.types.monad α) :
    representation.monadic value computation c ↔
      Runs host environment error value computation (run c)
  /-- The image of the failure with an error that a value represents, where the computations of
  the interpretation fail, is the failure with an error that the value represents. -/
  run_throw {α : Type} {errorType : SemanticType}
    {failing : MonadExceptOf (errorType.Denotation interpretation.types) interpretation.types.monad}
    (failure : interpretation.failure = some ⟨errorType, failing⟩) {held : Value}
    {e : errorType.Denotation interpretation.types} :
    Represents host representation errorType held e →
      ∃ raised, run (α := α) (letI := failing; throw e) = throwThe Error raised ∧ error held raised

variable {host} {representation : Representation interpretation}

/-- The call of an arrow function between parentheses at expressions gives what its body gives in
the environment of its parameters bound to the values of the expressions. -/
theorem evaluates_callArrow {environment : Environment} {parameters : List JavaScript.Parameter}
    {body : JavaScript.Body} {arguments : List JavaScript.Expression} {values : List Value}
    {bound : Environment} {result : Value}
    (evaluated : EvaluatesAll host environment arguments values)
    (binds : bindParameters? parameters values = some bound)
    (gives : EvaluatesBody host (bound ++ environment) body result) :
    Evaluates host environment
      (.call (.parenthesized (.arrow [] parameters .inline none body)) arguments) result :=
  .callParenthesized (.call (by simp) (by simp) .arrow evaluated (.closure binds gives))

/-- The object of a success with a value evaluates to a literal object that is the outcome of the
value. -/
theorem outcome_successOf {Error α : Type} {error : Value → Error → Prop}
    {value : Value → α → Prop} {environment : Environment} {expression : JavaScript.Expression}
    {held : Value} {a : α} (evaluated : Evaluates host environment expression held)
    (represents : value held a) :
    ∃ outcome, Evaluates host environment (Plain.successOf expression) outcome ∧
      Outcome error value outcome (.ok a) :=
  ⟨_, .parenthesized (.object (.cons .literal (.cons evaluated .nil))),
    _, rfl, rfl, held, rfl, represents⟩

/-- The expression that runs a computation in the environment and goes on with a body at the
object of its success evaluates to the outcome of the bind of the outcome of the computation and
what the body gives, where the body gives an outcome at every value of the computation, which the
property {lit}`value` of the object gives. -/
theorem evaluates_onSuccessOf {Error α β : Type} {error : Value → Error → Prop}
    {value : Value → α → Prop} {result : Value → β → Prop} {environment : Environment}
    {computation name : String} {body : JavaScript.Expression} {function argument first : Value}
    {o : Except Error α} {k : α → Except Error β}
    (looked : environment.lookup computation = some function)
    (argumentLooked : environment.lookup "environment" = some argument)
    (calls : Calls host function .undefined [argument] first)
    (gives : Outcome error value first o)
    (continues : ∀ a held, o = .ok a →
      host.Property first "value" held →
      value held a →
      ∃ outcome, Evaluates host ((name, first) :: environment) body outcome ∧
        Outcome error result outcome (k a)) :
    ∃ outcome, Evaluates host environment (Plain.onSuccessOf computation name body) outcome ∧
      Outcome error result outcome (o.bind k) := by
  have named : List.lookup name ((name, first) :: environment) = some first := by simp
  have evaluated : EvaluatesAll host environment
      [.call (.identifier computation) [.identifier "environment"]] [first] :=
    .cons (.call (by simp) (by simp) (.identifier looked) (.cons (.identifier argumentLooked) .nil)
      calls) .nil
  cases o with
  | ok a =>
    obtain ⟨properties, rfl, tagged, held, valued, represents⟩ := gives
    obtain ⟨outcome, bodyEvaluates, isOutcome⟩ :=
      continues a held rfl valued represents
    exact ⟨outcome, evaluates_callArrow evaluated rfl (.expression (.conditionalTrue
      (.compare (.member (.identifier named) tagged) .literal rfl) bodyEvaluates)), isOutcome⟩
  | error e =>
    obtain ⟨properties, rfl, tagged, failure⟩ := gives
    exact ⟨_, evaluates_callArrow evaluated rfl (.expression (.conditionalFalse
      (.compare (.member (.identifier named) tagged) .literal rfl) (.identifier named))),
      properties, rfl, tagged, failure⟩

/-- The rule of the value of a computation writes the function of the environment that gives the
object of the success of the value, so its assumption holds under the hypothesis. -/
theorem assumption_monadPure (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadPure := by
  intro item environment value x expression ⟨held, evaluated, represents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Plain.rule, Realization.implemented.injEq]
    at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons evaluated .nil) rfl (.expression .arrow), ?_⟩
  change representation.monadic _ _ (letI := interpretation.monadInstance; pure x)
  rw [hypothesis.monadic_iff, hypothesis.run_pure]
  intro this argument r rest _
  obtain ⟨outcome, evaluates, isOutcome⟩ := outcome_successOf (error := hypothesis.error)
    (Evaluates.identifier rfl : Evaluates host (("environment", argument) :: ("value", held) ::
      environment) (.identifier "value") held) represents
  exact ⟨outcome, .closure rfl (.expression evaluates), isOutcome⟩

/-- The rule of the failure of a computation writes the function of the environment that gives the
object of the failure with the error, so its assumption holds under the hypothesis. -/
theorem assumption_computationFail (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .computationFail := by
  intro errorType failing failure item environment error e expression
    ⟨held, evaluated, represents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Plain.rule, Realization.implemented.injEq]
    at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons evaluated .nil) rfl (.expression .arrow), ?_⟩
  obtain ⟨raised, thrown, raisedRepresents⟩ :=
    hypothesis.run_throw (α := item.Denotation interpretation.types) failure represents
  change representation.monadic _ _ (letI := failing; throw e)
  rw [hypothesis.monadic_iff, thrown]
  intro this argument r rest _
  exact ⟨_, .closure rfl (.expression (.parenthesized (.object
    (.cons .literal (.cons (.identifier rfl) .nil))))), _, rfl, rfl, held, rfl, raisedRepresents⟩

/-- The rule of the bind of a computation and a function writes the function of the environment
that runs the computation and then the computation that the function gives at its value, so its
assumption holds under the hypothesis. -/
theorem assumption_monadBind (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadBind := by
  intro domain codomain environment computation function c f expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Plain.rule, Realization.implemented.injEq]
    at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons firstEvaluates (.cons secondEvaluates .nil)) rfl
    (.expression .arrow), ?_⟩
  change representation.monadic _ _ (letI := interpretation.monadInstance; c >>= f)
  rw [hypothesis.monadic_iff, hypothesis.run_bind (α := domain.Denotation interpretation.types)
    (β := codomain.Denotation interpretation.types) c f]
  have firstRuns := (hypothesis.monadic_iff (α := domain.Denotation interpretation.types) _ _
    c).mp firstRepresents
  intro this argument r rest environmentRepresents
  obtain ⟨outcome, calls, gives⟩ := firstRuns .undefined argument r [] environmentRepresents
  obtain ⟨last, evaluates, isOutcome⟩ := evaluates_onSuccessOf (result := Represents host
      representation codomain) (k := fun a ↦ hypothesis.run (f a) r)
      (environment := ("environment", argument) :: ("f", second) :: ("computation", first) ::
        environment) (computation := "computation") (name := "result")
      (body := .call (.call (.identifier "f") [.member (.identifier "result") "value"])
        [.identifier "environment"]) rfl rfl calls gives
    fun a held _ heldProperty heldRepresents ↦ by
      obtain ⟨next, nextCalls, nextRepresents⟩ :=
        secondRepresents .undefined held a [] heldRepresents
      obtain ⟨final, finalCalls, finalGives⟩ :=
        (hypothesis.monadic_iff (α := codomain.Denotation interpretation.types) _ _ (f a)).mp
          nextRepresents .undefined argument r [] environmentRepresents
      exact ⟨final, .call (by simp) (by simp)
        (.call (by simp) (by simp) (.identifier rfl)
          (.cons (.member (.identifier rfl) heldProperty) .nil) nextCalls)
        (.cons (.identifier rfl) .nil) finalCalls, finalGives⟩
  exact ⟨last, .closure rfl (.expression evaluates), isOutcome⟩

/-- The rule of the map of a computation by a function writes the function of the environment that
runs the computation and gives the object of the success of the value of the function at its
value, so its assumption holds under the hypothesis. -/
theorem assumption_monadMap (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadMap := by
  intro domain codomain environment function computation f c expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Plain.rule, Realization.implemented.injEq]
    at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons firstEvaluates (.cons secondEvaluates .nil)) rfl
    (.expression .arrow), ?_⟩
  change representation.monadic _ _ (letI := interpretation.monadInstance; f <$> c)
  rw [hypothesis.monadic_iff, hypothesis.run_map (α := domain.Denotation interpretation.types)
    (β := codomain.Denotation interpretation.types) f c]
  have secondRuns := (hypothesis.monadic_iff (α := domain.Denotation interpretation.types) _ _
    c).mp secondRepresents
  intro this argument r rest environmentRepresents
  obtain ⟨outcome, calls, gives⟩ := secondRuns .undefined argument r [] environmentRepresents
  obtain ⟨last, evaluates, isOutcome⟩ := evaluates_onSuccessOf (result := Represents host
      representation codomain) (k := fun a ↦ .ok (f a))
      (environment := ("environment", argument) :: ("computation", second) :: ("f", first) ::
        environment) (computation := "computation") (name := "result")
      (body := Plain.successOf (.call (.identifier "f") [.member (.identifier "result") "value"]))
      rfl rfl calls gives
    fun a held _ heldProperty heldRepresents ↦ by
      obtain ⟨mapped, mappedCalls, mappedRepresents⟩ :=
        firstRepresents .undefined held a [] heldRepresents
      exact outcome_successOf (.call (by simp) (by simp) (.identifier rfl)
        (.cons (.member (.identifier rfl) heldProperty) .nil) mappedCalls) mappedRepresents
  refine ⟨last, .closure rfl (.expression evaluates), ?_⟩
  have mapped : (f <$> hypothesis.run c) r = (hypothesis.run c r).bind fun a ↦ .ok (f a) := by
    change Except.map f (hypothesis.run c r) = _
    cases hypothesis.run c r <;> rfl
  rw [mapped]
  exact isOutcome

/-- The rule of the binary map of two computations by a function writes the function of the
environment that runs the first computation and then the second, and gives the object of the
success of the value of the function at their values, so its assumption holds under the
hypothesis. -/
theorem assumption_monadMap₂ (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadMap₂ := by
  intro firstType secondType codomain environment function left right f x y expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨third, thirdEvaluates, thirdRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule, Plain.rule, Realization.implemented.injEq]
    at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow
    (.cons firstEvaluates (.cons secondEvaluates (.cons thirdEvaluates .nil))) rfl
    (.expression .arrow), ?_⟩
  change representation.monadic _ _
    (letI := interpretation.monadInstance; Applicative.map₂ f x y)
  rw [hypothesis.monadic_iff, hypothesis.run_map₂ (α := firstType.Denotation interpretation.types)
    (β := secondType.Denotation interpretation.types)
    (γ := codomain.Denotation interpretation.types) f x y]
  have secondRuns := (hypothesis.monadic_iff (α := firstType.Denotation interpretation.types) _ _
    x).mp secondRepresents
  have thirdRuns := (hypothesis.monadic_iff (α := secondType.Denotation interpretation.types) _ _
    y).mp thirdRepresents
  intro this argument r rest environmentRepresents
  obtain ⟨leftOutcome, leftCalls, leftGives⟩ :=
    secondRuns .undefined argument r [] environmentRepresents
  obtain ⟨last, evaluates, isOutcome⟩ := evaluates_onSuccessOf (result := Represents host
      representation codomain)
      (k := fun a ↦ (hypothesis.run y r).bind fun b ↦ .ok (f a b))
      (environment := ("environment", argument) :: ("second", third) :: ("first", second) ::
        ("f", first) :: environment) (computation := "first") (name := "left")
      (body := Plain.onSuccessOf "second" "right" (Plain.successOf (.call
        (.call (.identifier "f") [.member (.identifier "left") "value"])
        [.member (.identifier "right") "value"])))
      rfl rfl leftCalls leftGives
    fun a leftHeld _ leftProperty leftRepresents ↦ by
      obtain ⟨rightOutcome, rightCalls, rightGives⟩ :=
        thirdRuns .undefined argument r [] environmentRepresents
      obtain ⟨applied, appliedCalls, appliedRepresents⟩ :=
        firstRepresents .undefined leftHeld a [] leftRepresents
      exact evaluates_onSuccessOf (result := Represents host representation codomain)
        (k := fun b ↦ .ok (f a b)) rfl rfl rightCalls rightGives
        fun b rightHeld _ rightProperty rightRepresents ↦ by
          obtain ⟨mapped, mappedCalls, mappedRepresents⟩ :=
            appliedRepresents .undefined rightHeld b [] rightRepresents
          exact outcome_successOf (.call (by simp) (by simp)
            (.call (by simp) (by simp) (.identifier rfl)
              (.cons (.member (.identifier rfl) leftProperty) .nil) appliedCalls)
            (.cons (.member (.identifier rfl) rightProperty) .nil) mappedCalls) mappedRepresents
  refine ⟨last, .closure rfl (.expression evaluates), ?_⟩
  have mapped : Applicative.map₂ f (hypothesis.run x) (hypothesis.run y) r =
      (hypothesis.run x r).bind fun a ↦ (hypothesis.run y r).bind fun b ↦ .ok (f a b) := by
    change Except.bind (Except.map f (hypothesis.run x r))
      (fun g ↦ Except.map g (hypothesis.run y r)) = _
    cases hypothesis.run x r <;> cases hypothesis.run y r <;> rfl
  rw [mapped]
  exact isOutcome

end Translator.Correctness.Target.JavaScript.Runtime.Plain
