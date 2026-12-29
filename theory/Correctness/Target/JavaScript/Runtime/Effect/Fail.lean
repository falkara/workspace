/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect.Fail
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Fail

The module proves, under the hypothesis of the runtime Effect, the assumption of the computation
that fails with an error, which the rule writes by {lit}`Effect.fail`.

## Implementation Notes

The hypothesis gives the effect of {lit}`Effect.fail` at the error and the image of
{name}`MonadExcept.throw` by the specification of the runtime, a failure with an error that the same
value represents, and the model of the fiber tells that the effect agrees with the image.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the failure of a computation writes {lit}`Effect.fail`, so its assumption holds
where the host runs the model of the fiber. -/
theorem assumption_computationFail (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .computationFail := by
  intro errorType failing failure item environment error e expression
    ⟨held, evaluated, represents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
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

end Translator.Correctness.Target.JavaScript.Runtime.Effect
