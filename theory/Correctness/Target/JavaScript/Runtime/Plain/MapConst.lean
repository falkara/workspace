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
# MapConst

The module proves, under the hypothesis of the runtime of plain objects, the assumption of the map
of a computation to a constant value, which the rule writes as the function of the environment that
runs the computation and gives the object of the success of the value.

## Implementation Notes

The map of {name}`Except` to a constant value is the bind of the outcome and the success of the
value, which the proof states, so it takes the outcome as
{name}`Translator.Correctness.Target.JavaScript.Runtime.Plain.evaluates_onSuccessOf` gives it.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the map of a computation to a constant value writes the function of the environment
that runs the computation and gives the object of the success of the value, so its assumption holds
under the hypothesis. -/
theorem assumption_monadMapConst (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadMapConst := by
  intro item discarded environment value computation x c expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons firstEvaluates (.cons secondEvaluates .nil)) rfl
    (.expression .arrow), ?_⟩
  change representation.monadic _ _ (letI := interpretation.monadInstance; Functor.mapConst x c)
  rw [hypothesis.monadic_iff,
    hypothesis.isMonadHom.map_mapConst (α := item.Denotation interpretation.types)
      (β := discarded.Denotation interpretation.types) x c]
  have secondRuns := (hypothesis.monadic_iff (α := discarded.Denotation interpretation.types) _ _
    c).mp secondRepresents
  intro this argument r rest environmentRepresents
  obtain ⟨outcome, calls, gives⟩ := secondRuns .undefined argument r [] environmentRepresents
  obtain ⟨last, evaluates, isOutcome⟩ := evaluates_onSuccessOf (result := Represents host
      representation item) (k := fun _ ↦ .ok x)
      (environment := ("environment", argument) :: ("computation", second) :: ("value", first) ::
        environment) (computation := "computation") (name := "result")
      (body := Plain.successOf (.identifier "value")) rfl rfl calls gives
    fun _ _ _ _ _ ↦ outcome_successOf (.identifier rfl) firstRepresents
  refine ⟨last, .closure rfl (.expression evaluates), ?_⟩
  have mapped : (Functor.mapConst x (hypothesis.run c) : ReaderT _ (Except _) _) r =
      (hypothesis.run c r).bind fun _ ↦ .ok x := by
    change Except.map (fun _ ↦ x) (hypothesis.run c r) = _
    cases hypothesis.run c r <;> rfl
  rw [mapped]
  exact isOutcome

end Translator.Correctness.Target.JavaScript.Runtime.Plain
