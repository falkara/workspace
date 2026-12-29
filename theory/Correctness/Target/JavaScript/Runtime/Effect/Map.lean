/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect.Map
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Map

The module proves, under the hypothesis of the runtime Effect, the assumption of the map of a
computation by a function, which the rule writes by {lit}`Effect.map`.

## Implementation Notes

The hypothesis gives the effect of {lit}`Effect.map` at the computation and the function and the
image of {name}`Functor.map` by the specification of the runtime, and the model of the fiber tells
that the effect agrees with the image where the call of the function at every value of the
computation represents the value of the function.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the map of a computation by a function writes {lit}`Effect.map`, so its assumption
holds where the host runs the model of the fiber. -/
theorem assumption_monadMap (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadMap := by
  intro domain codomain environment function computation f c expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.map second first
  refine ⟨effect, .call (by simp) (by simp) .symbol
    (.cons secondEvaluates (.cons firstEvaluates .nil)) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := codomain.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; f <$> c)).mpr ?_
  rw [hypothesis.isMonadHom.map_map (α := domain.Denotation interpretation.types)
    (β := codomain.Denotation interpretation.types) f c]
  exact Fiber.agrees_map found
    ((hypothesis.monadic_iff (α := domain.Denotation interpretation.types) _ _ c).mp
      secondRepresents)
    fun held a represents ↦ firstRepresents .undefined held a [] represents

end Translator.Correctness.Target.JavaScript.Runtime.Effect
