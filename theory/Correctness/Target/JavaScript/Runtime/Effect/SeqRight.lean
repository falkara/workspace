/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect.SeqRight
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# SeqRight

The module proves, under the hypothesis of the runtime Effect, the assumption of the computation
that runs two computations and gives the value of the second, which the rule writes by
{lit}`Effect.zipWith` of the first, the effect that {lit}`Effect.suspend` takes from the thunk, and
the function that gives the second of two values.

## Implementation Notes

The binary map of the images by the function that gives the second of two values is the computation
that gives the value of the second image in the monad that reads an environment and may fail.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the computation that runs two computations and gives the value of the second writes
{lit}`Effect.zipWith` of the first and the effect that the thunk suspends, so its assumption holds
where the host runs the model of the fiber. -/
theorem assumption_monadSeqRight (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadSeqRight := by
  intro item discarded environment computation thunk x t expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨suspended, suspends, suspendedFound⟩ := hypothesis.suspend second
  obtain ⟨effect, calls, found⟩ := hypothesis.zipWith first suspended
    (.closure environment [.mk (.identifier "_first") none, .mk (.identifier "second") none]
      (.expression (.identifier "second")))
  refine ⟨effect, .call (by simp) (by simp) .symbol (.cons firstEvaluates (.cons
    (.call (by simp) (by simp) .symbol (.cons secondEvaluates .nil) suspends)
    (.cons .arrow .nil))) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; x *> t ())).mpr ?_
  rw [hypothesis.isMonadHom.map_seqRight (α := discarded.Denotation interpretation.types)
    (β := item.Denotation interpretation.types) x fun _ ↦ t ()]
  obtain ⟨next, nextCalls, nextRepresents⟩ := calls_thunk host representation hypothesis.omits
    secondRepresents
  have kept : hypothesis.run x *> hypothesis.run (t ()) =
      Applicative.map₂ (fun _ b ↦ b) (hypothesis.run x) (hypothesis.run (t ())) := by
    funext r
    change Except.bind (hypothesis.run x r) (fun _ ↦ hypothesis.run (t ()) r) =
      Except.bind (Except.map (fun _ b ↦ b) (hypothesis.run x r))
        fun g ↦ Except.map g (hypothesis.run (t ()) r)
    cases hypothesis.run x r <;> cases hypothesis.run (t ()) r <;> rfl
  rw [kept]
  exact Fiber.agrees_zipWith found
    ((hypothesis.monadic_iff (α := discarded.Denotation interpretation.types) _ _ x).mp
      firstRepresents)
    (Fiber.agrees_suspend suspendedFound nextCalls
      ((hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _ (t ())).mp
        nextRepresents))
    fun _ _ other _ _ otherRepresents ↦
      ⟨other, .closure rfl (.expression (.identifier rfl)), otherRepresents⟩

end Translator.Correctness.Target.JavaScript.Runtime.Effect
