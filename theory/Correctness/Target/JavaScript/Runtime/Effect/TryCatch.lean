/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect.TryCatch
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# TryCatch

The module proves, under the hypothesis of the runtime Effect, the assumption of the handling of
the failure of a computation, which the rule writes by {lit}`Effect.catch`.

## Implementation Notes

The hypothesis gives the image of {name}`MonadExcept.tryCatch` as the handling of the failure of the
image by a handler that gives, at an error that a value represents, the image of what the handler
of Lean gives, and the model of the fiber tells that the catch agrees with it, as the fiber calls
the handler at the error alone.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the handling of the failure of a computation writes {lit}`Effect.catch`, so its
assumption holds where the host runs the model of the fiber. -/
theorem assumption_computationTryCatch (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .computationTryCatch := by
  intro errorType failing failure item environment computation handler c h expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.catch first second
  refine ⟨effect, .call (by simp) (by simp) .symbol
    (.cons firstEvaluates (.cons secondEvaluates .nil)) calls, ?_⟩
  obtain ⟨k, handled, handles⟩ :=
    hypothesis.run_tryCatch (α := item.Denotation interpretation.types) failure c h
  refine (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    (letI := failing; tryCatch c h)).mpr ?_
  rw [handled]
  exact Fiber.agrees_catch found
    ((hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _ c).mp
      firstRepresents)
    fun held raised represents ↦ by
      obtain ⟨e, errorRepresents, handledAt⟩ := handles held raised represents
      obtain ⟨next, nextCalls, nextRepresents⟩ :=
        secondRepresents .undefined held e [] errorRepresents
      refine ⟨next, nextCalls, ?_⟩
      change Fiber.Agrees _ _ _ _ next (k raised)
      rw [handledAt]
      exact (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _ (h e)).mp
        nextRepresents

end Translator.Correctness.Target.JavaScript.Runtime.Effect
