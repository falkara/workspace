/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect.Pure
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Pure

The module proves, under the hypothesis of the runtime Effect, the assumption of the computation
that gives a value, which the rule writes by {lit}`Effect.succeed`.

## Implementation Notes

The hypothesis gives the effect of {lit}`Effect.succeed` at the value and the image of
{name}`Pure.pure` by the specification of the runtime, and the model of the fiber tells that the
effect agrees with the image.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the value of a computation writes {lit}`Effect.succeed`, so its assumption holds
where the host runs the model of the fiber. -/
theorem assumption_monadPure (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadPure := by
  intro item environment value x expression ⟨held, evaluated, represents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.succeed held
  refine ⟨effect, .call (by simp) (by simp) .symbol (.cons evaluated .nil) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; pure x)).mpr ?_
  rw [hypothesis.isMonadHom.map_pure]
  exact Fiber.agrees_succeed found represents

end Translator.Correctness.Target.JavaScript.Runtime.Effect
