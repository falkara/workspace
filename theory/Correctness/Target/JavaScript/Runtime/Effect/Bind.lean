/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect.Bind
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Bind

The module proves, under the hypothesis of the runtime Effect, the assumption of the bind of a
computation and a function, which the rule writes by {lit}`Effect.flatMap`.

## Implementation Notes

The hypothesis gives the effect of {lit}`Effect.flatMap` at the computation and the function and the
image of {name}`Bind.bind` by the specification of the runtime, and the model of the fiber tells
that the effect agrees with the image where the call of the function at every value of the
computation is an effect that agrees with the image of the computation of the function.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the bind of a computation and a function writes {lit}`Effect.flatMap`, so its
assumption holds where the host runs the model of the fiber. -/
theorem assumption_monadBind (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadBind := by
  intro domain codomain environment computation function c f expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.flatMap first second
  refine ⟨effect, .call (by simp) (by simp) .symbol
    (.cons firstEvaluates (.cons secondEvaluates .nil)) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := codomain.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; c >>= f)).mpr ?_
  rw [hypothesis.isMonadHom.map_bind (α := domain.Denotation interpretation.types)
    (β := codomain.Denotation interpretation.types) c f]
  exact Fiber.agrees_flatMap found
    ((hypothesis.monadic_iff (α := domain.Denotation interpretation.types) _ _ c).mp
      firstRepresents)
    fun held a represents ↦ by
      obtain ⟨next, nextCalls, nextRepresents⟩ :=
        secondRepresents .undefined held a [] represents
      exact ⟨next, nextCalls, (hypothesis.monadic_iff
        (α := codomain.Denotation interpretation.types) _ _ (f a)).mp nextRepresents⟩

end Translator.Correctness.Target.JavaScript.Runtime.Effect
