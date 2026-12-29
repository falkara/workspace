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
# Bind

The module proves, under the hypothesis of the runtime of plain objects, the assumption of the bind
of a computation and a function, which the rule writes as the function of the environment that runs
the computation and then the computation that the function gives at its value.

## Implementation Notes

The proof runs the computation by the hypothesis and goes on at the object of its success by
{name}`Translator.Correctness.Target.JavaScript.Runtime.Plain.evaluates_onSuccessOf`, where the
call of the function at the value gives a computation that runs in the same environment.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the bind of a computation and a function writes the function of the environment
that runs the computation and then the computation that the function gives at its value, so its
assumption holds under the hypothesis. -/
theorem assumption_monadBind (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadBind := by
  intro domain codomain environment computation function c f expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons firstEvaluates (.cons secondEvaluates .nil)) rfl
    (.expression .arrow), ?_⟩
  change representation.monadic _ _ (letI := interpretation.monadInstance; c >>= f)
  rw [hypothesis.monadic_iff,
    hypothesis.isMonadHom.map_bind (α := domain.Denotation interpretation.types)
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

end Translator.Correctness.Target.JavaScript.Runtime.Plain
