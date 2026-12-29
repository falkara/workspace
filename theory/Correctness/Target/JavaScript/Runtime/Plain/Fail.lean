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
# Fail

The module proves, under the hypothesis of the runtime of plain objects, the assumption of the
computation that fails with an error, which the rule writes as the function of the environment that
gives the object of the failure of the error.

## Implementation Notes

The hypothesis gives the image of {name}`MonadExcept.throw`, a failure with an error that the same
value represents, and the model of JavaScript evaluates the literal object of the failure itself.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the failure of a computation writes the function of the environment that gives the
object of the failure with the error, so its assumption holds under the hypothesis. -/
theorem assumption_computationFail (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .computationFail := by
  intro errorType failing failure item environment error e expression
    ⟨held, evaluated, represents⟩ ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons evaluated .nil) rfl (.expression .arrow), ?_⟩
  obtain ⟨raised, thrown, raisedRepresents⟩ :=
    hypothesis.run_throw (α := item.Denotation interpretation.types) failure represents
  change representation.monadic _ _ (letI := failing; throw e)
  rw [hypothesis.monadic_iff, thrown]
  intro this argument r rest _
  exact ⟨_, .closure rfl (.expression (.parenthesized (.object
    (.cons .literal (.cons (.identifier rfl) .nil))))), _, rfl, rfl, held, rfl, raisedRepresents⟩

end Translator.Correctness.Target.JavaScript.Runtime.Plain
