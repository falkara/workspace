/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import all Correctness.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect.Map2
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Map2

The module proves, under the hypothesis of the runtime Effect, the assumption of the binary map of
two computations by a function, which the rule writes by {lit}`Effect.zipWith` with the function of
both parameters.

## Implementation Notes

The binary map of the runtime Effect takes the function of both parameters that the template merges
from the function of the theory, a function that gives a function, so its assumption rests on the
call of the merged function, which gives what the call of the function at the first value gives at
the second.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the binary map of two computations by a function writes {lit}`Effect.zipWith` with
the function of both parameters, so its assumption holds where the host runs the model of the
fiber. -/
theorem assumption_monadMap₂ (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadMap₂ := by
  intro firstType secondType codomain environment function left right f x y expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨third, thirdEvaluates, thirdRepresents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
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
