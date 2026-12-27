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
# Map

The module proves, under the hypothesis of the runtime of plain objects, the assumption of the map
of a computation by a function, which the rule writes as the function of the environment that runs
the computation and gives the object of the success of the value of the function at its value.

## Implementation Notes

The map of {name}`Except` is the bind of the outcome and the success of the function at its value,
which the proof states, so it takes the outcome as
{name}`Translator.Correctness.Target.JavaScript.Runtime.Plain.evaluates_onSuccessOf` gives it.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the map of a computation by a function writes the function of the environment that
runs the computation and gives the object of the success of the value of the function at its
value, so its assumption holds under the hypothesis. -/
theorem assumption_monadMap (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadMap := by
  intro domain codomain environment function computation f c expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons firstEvaluates (.cons secondEvaluates .nil)) rfl
    (.expression .arrow), ?_⟩
  change representation.monadic _ _ (letI := interpretation.monadInstance; f <$> c)
  rw [hypothesis.monadic_iff,
    hypothesis.isMonadHom.map_map (α := domain.Denotation interpretation.types)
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

end Translator.Correctness.Target.JavaScript.Runtime.Plain
