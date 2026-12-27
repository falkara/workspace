/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Plain
public import Translator.Target.JavaScript.Runtime.Plain

import all Translator.Target.JavaScript.Runtime.Plain
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Seq

The module proves, under the hypothesis of the runtime of plain objects, the assumption of the
sequential application, which the rule writes as the function of the environment that runs the
computation of the function and then the computation of the thunk, and gives the object of the
success of the value of the function at its value.

## Implementation Notes

The function is the property {lit}`value` of the object of an outcome, so its call is the call of a
property, with the object as {lit}`this`, which a value that represents a function leaves open.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the sequential application writes the function of the environment that runs the
computation of the function and then the computation of the thunk, and gives the object of the
success of the value of the function at its value, so its assumption holds under the
hypothesis. -/
theorem assumption_monadSeq (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadSeq := by
  intro domain codomain environment function thunk f t expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons firstEvaluates (.cons secondEvaluates .nil)) rfl
    (.expression .arrow), ?_⟩
  change representation.monadic _ _ (letI := interpretation.monadInstance; f <*> t ())
  rw [hypothesis.monadic_iff,
    hypothesis.isMonadHom.map_seq (α := domain.Denotation interpretation.types)
      (β := codomain.Denotation interpretation.types) f fun _ ↦ t ()]
  have firstRuns := (hypothesis.monadic_iff (α := domain.Denotation interpretation.types →
    codomain.Denotation interpretation.types) _ _ f).mp firstRepresents
  obtain ⟨next, nextCalls, nextRepresents⟩ := calls_thunk host representation hypothesis.omits
    secondRepresents
  have nextRuns := (hypothesis.monadic_iff (α := domain.Denotation interpretation.types) _ _
    (t ())).mp nextRepresents
  intro this argument r rest environmentRepresents
  obtain ⟨leftOutcome, leftCalls, leftGives⟩ :=
    firstRuns .undefined argument r [] environmentRepresents
  obtain ⟨rightOutcome, rightCalls, rightGives⟩ :=
    nextRuns .undefined argument r [] environmentRepresents
  obtain ⟨last, evaluates, isOutcome⟩ := evaluates_onSuccessOf (result := Represents host
      representation codomain)
      (k := fun g ↦ (hypothesis.run (t ()) r).bind fun a ↦ .ok (g a))
      (environment := ("environment", argument) :: ("thunk", second) :: ("computation", first) ::
        environment) (computation := "computation") (name := "mapping")
      (body := Plain.forcedOf "thunk" "second" (Plain.onSuccessOf "second" "argument"
        (Plain.successOf (.call (.member (.identifier "mapping") "value")
          [.member (.identifier "argument") "value"]))))
      rfl rfl leftCalls leftGives
    fun g leftHeld _ leftProperty leftRepresents ↦ by
      obtain ⟨inner, innerEvaluates, innerOutcome⟩ := evaluates_onSuccessOf
        (result := Represents host representation codomain) (k := fun a ↦ .ok (g a))
        (environment := ("second", next) :: ("mapping", leftOutcome) ::
          ("environment", argument) :: ("thunk", second) :: ("computation", first) :: environment)
        (computation := "second") (name := "argument")
        (body := Plain.successOf (.call (.member (.identifier "mapping") "value")
          [.member (.identifier "argument") "value"]))
        rfl rfl rightCalls rightGives
        fun a rightHeld _ rightProperty rightRepresents ↦ by
          obtain ⟨applied, appliedCalls, appliedRepresents⟩ :=
            leftRepresents leftOutcome rightHeld a [] rightRepresents
          exact outcome_successOf (.method (.identifier rfl) leftProperty
            (.cons (.member (.identifier rfl) rightProperty) .nil) appliedCalls) appliedRepresents
      exact ⟨inner, evaluates_forcedOf rfl nextCalls innerEvaluates, innerOutcome⟩
  refine ⟨last, .closure rfl (.expression evaluates), ?_⟩
  have mapped : (hypothesis.run f <*> hypothesis.run (t ())) r =
      (hypothesis.run f r).bind fun g ↦ (hypothesis.run (t ()) r).bind fun a ↦ .ok (g a) := by
    change Except.bind (hypothesis.run f r) (fun g ↦ Except.map g (hypothesis.run (t ()) r)) = _
    cases hypothesis.run f r <;> cases hypothesis.run (t ()) r <;> rfl
  rw [mapped]
  exact isOutcome

end Translator.Correctness.Target.JavaScript.Runtime.Plain
