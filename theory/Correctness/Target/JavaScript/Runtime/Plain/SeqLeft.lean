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
# SeqLeft

The module proves, under the hypothesis of the runtime of plain objects, the assumption of the
computation that runs two computations and gives the value of the first, which the rule writes as
the function of the environment that runs both and gives the object of the outcome of the first.

## Implementation Notes

The object of the outcome of the first computation is the outcome of the whole where the second
succeeds, so the proof takes what the object is from the run of the first computation.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the computation that runs two computations and gives the value of the first writes
the function of the environment that runs both and gives the object of the outcome of the first, so
its assumption holds under the hypothesis. -/
theorem assumption_monadSeqLeft (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .monadSeqLeft := by
  intro item discarded environment computation thunk x t expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons firstEvaluates (.cons secondEvaluates .nil)) rfl
    (.expression .arrow), ?_⟩
  change representation.monadic _ _ (letI := interpretation.monadInstance; x <* t ())
  rw [hypothesis.monadic_iff,
    hypothesis.isMonadHom.map_seqLeft (α := item.Denotation interpretation.types)
      (β := discarded.Denotation interpretation.types) x fun _ ↦ t ()]
  have firstRuns := (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    x).mp firstRepresents
  obtain ⟨next, nextCalls, nextRepresents⟩ := calls_thunk host representation hypothesis.omits
    secondRepresents
  have nextRuns := (hypothesis.monadic_iff (α := discarded.Denotation interpretation.types) _ _
    (t ())).mp nextRepresents
  intro this argument r rest environmentRepresents
  obtain ⟨leftOutcome, leftCalls, leftGives⟩ :=
    firstRuns .undefined argument r [] environmentRepresents
  obtain ⟨rightOutcome, rightCalls, rightGives⟩ :=
    nextRuns .undefined argument r [] environmentRepresents
  obtain ⟨last, evaluates, isOutcome⟩ := evaluates_onSuccessOf (result := Represents host
      representation item)
      (k := fun a ↦ (hypothesis.run (t ()) r).bind fun _ ↦ .ok a)
      (environment := ("environment", argument) :: ("thunk", second) :: ("first", first) ::
        environment) (computation := "first") (name := "left")
      (body := Plain.forcedOf "thunk" "second" (Plain.onSuccessOf "second" "right"
        (.identifier "left")))
      rfl rfl leftCalls leftGives
    fun a _ succeeds _ _ ↦ by
      obtain ⟨inner, innerEvaluates, innerOutcome⟩ := evaluates_onSuccessOf
        (result := Represents host representation item) (k := fun _ ↦ .ok a)
        (environment := ("second", next) :: ("left", leftOutcome) ::
          ("environment", argument) :: ("thunk", second) :: ("first", first) :: environment)
        (computation := "second") (name := "right") (body := .identifier "left")
        rfl rfl rightCalls rightGives
        fun _ _ _ _ _ ↦ ⟨leftOutcome, .identifier rfl, by rw [← succeeds]; exact leftGives⟩
      exact ⟨inner, evaluates_forcedOf rfl nextCalls innerEvaluates, innerOutcome⟩
  refine ⟨last, .closure rfl (.expression evaluates), ?_⟩
  have mapped : (hypothesis.run x <* hypothesis.run (t ())) r =
      (hypothesis.run x r).bind fun a ↦ (hypothesis.run (t ()) r).bind fun _ ↦ .ok a := by
    change Except.bind (hypothesis.run x r)
      (fun a ↦ Except.bind (hypothesis.run (t ()) r) fun _ ↦ .ok a) = _
    rfl
  rw [mapped]
  exact isOutcome

end Translator.Correctness.Target.JavaScript.Runtime.Plain
