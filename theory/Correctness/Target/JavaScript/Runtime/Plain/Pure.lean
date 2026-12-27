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
# Pure

The module proves, under the hypothesis of the runtime of plain objects, the assumption of the
computation that gives a value, which the rule writes as the function of the environment that gives
the object of the success of the value.

## Implementation Notes

The model of JavaScript evaluates the arrow function and the literal object itself, so the proof
rests on the hypothesis alone for the image of {name}`Pure.pure`.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the value of a computation writes the function of the environment that gives the
object of the success of the value, so its assumption holds under the hypothesis. -/
theorem assumption_monadPure (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadPure := by
  intro item environment value x expression ⟨held, evaluated, represents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons evaluated .nil) rfl (.expression .arrow), ?_⟩
  change representation.monadic _ _ (letI := interpretation.monadInstance; pure x)
  rw [hypothesis.monadic_iff, hypothesis.isMonadHom.map_pure]
  intro this argument r rest _
  obtain ⟨outcome, evaluates, isOutcome⟩ := outcome_successOf (error := hypothesis.error)
    (Evaluates.identifier rfl : Evaluates host (("environment", argument) :: ("value", held) ::
      environment) (.identifier "value") held) represents
  exact ⟨outcome, .closure rfl (.expression evaluates), isOutcome⟩

end Translator.Correctness.Target.JavaScript.Runtime.Plain
