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
# Map2

The module proves, under the hypothesis of the runtime of plain objects, the assumption of the
binary map of two computations by a function, which the rule writes as the function of the
environment that runs the first computation and then the second and gives the object of the success
of the value of the function at their values.

## Implementation Notes

The binary map of {name}`Except` is the bind of the outcome of the first computation and the bind of
the outcome of the second, which the proof states, so it takes the outcome as two nested uses of
{name}`Translator.Correctness.Target.JavaScript.Runtime.Plain.evaluates_onSuccessOf` give it.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the binary map of two computations by a function writes the function of the
environment that runs the first computation and then the second, and gives the object of the
success of the value of the function at their values, so its assumption holds under the
hypothesis. -/
theorem assumption_monadMap₂ (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadMap₂ := by
  intro firstType secondType codomain environment function left right f x y expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨third, thirdEvaluates, thirdRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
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
