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
# SeqRight

The module proves, under the hypothesis of the runtime of plain objects, the assumption of the
computation that runs two computations and gives the value of the second, which the rule writes as
the function of the environment that runs the first and then the second in the same environment.

## Implementation Notes

The object of the outcome of the second computation is the outcome of the whole where the first
succeeds, so the body runs the computation of the thunk and gives what it gives.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the computation that runs two computations and gives the value of the second writes
the function of the environment that runs the first and then the second in the same environment, so
its assumption holds under the hypothesis. -/
theorem assumption_monadSeqRight (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadSeqRight := by
  intro item discarded environment computation thunk x t expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons firstEvaluates (.cons secondEvaluates .nil)) rfl
    (.expression .arrow), ?_⟩
  change representation.monadic _ _ (letI := interpretation.monadInstance; x *> t ())
  rw [hypothesis.monadic_iff,
    hypothesis.isMonadHom.map_seqRight (α := discarded.Denotation interpretation.types)
      (β := item.Denotation interpretation.types) x fun _ ↦ t ()]
  have firstRuns := (hypothesis.monadic_iff (α := discarded.Denotation interpretation.types) _ _
    x).mp firstRepresents
  obtain ⟨next, nextCalls, nextRepresents⟩ := calls_thunk host representation hypothesis.omits
    secondRepresents
  have nextRuns := (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    (t ())).mp nextRepresents
  intro this argument r rest environmentRepresents
  obtain ⟨leftOutcome, leftCalls, leftGives⟩ :=
    firstRuns .undefined argument r [] environmentRepresents
  obtain ⟨rightOutcome, rightCalls, rightGives⟩ :=
    nextRuns .undefined argument r [] environmentRepresents
  obtain ⟨last, evaluates, isOutcome⟩ := evaluates_onSuccessOf (result := Represents host
      representation item) (k := fun _ ↦ hypothesis.run (t ()) r)
      (environment := ("environment", argument) :: ("thunk", second) :: ("first", first) ::
        environment) (computation := "first") (name := "left")
      (body := .call (.call (.identifier "thunk") []) [.identifier "environment"])
      rfl rfl leftCalls leftGives
    fun _ _ _ _ _ ↦ ⟨rightOutcome, .call (by simp) (by simp)
      (.call (by simp) (by simp) (.identifier rfl) .nil nextCalls)
      (.cons (.identifier rfl) .nil) rightCalls, rightGives⟩
  exact ⟨last, .closure rfl (.expression evaluates), isOutcome⟩

end Translator.Correctness.Target.JavaScript.Runtime.Plain
