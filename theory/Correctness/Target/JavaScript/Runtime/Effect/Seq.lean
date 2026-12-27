/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect.Seq
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# Seq

The module proves, under the hypothesis of the runtime Effect, the assumption of the sequential
application, which the rule writes by {lit}`Effect.zipWith` of the computation of the function, the
effect that {lit}`Effect.suspend` takes from the thunk, and the function that applies one value to
the other.

## Implementation Notes

The effect that the thunk suspends agrees with the image of the computation of the thunk, so the
binary map agrees with the binary map of the images by the application, which is the sequential
application of the images in the monad that reads an environment and may fail.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the sequential application writes {lit}`Effect.zipWith` of the computation of the
function and the effect that the thunk suspends, so its assumption holds where the host runs the
model of the fiber. -/
theorem assumption_monadSeq (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadSeq := by
  intro domain codomain environment function thunk f t expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨suspended, suspends, suspendedFound⟩ := hypothesis.suspend second
  obtain ⟨effect, calls, found⟩ := hypothesis.zipWith first suspended
    (.closure environment [.mk (.identifier "f") none, .mk (.identifier "a") none]
      (.expression (.call (.identifier "f") [.identifier "a"])))
  refine ⟨effect, .call (by simp) (by simp) .symbol (.cons firstEvaluates (.cons
    (.call (by simp) (by simp) .symbol (.cons secondEvaluates .nil) suspends)
    (.cons .arrow .nil))) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := codomain.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; f <*> t ())).mpr ?_
  rw [hypothesis.isMonadHom.map_seq (α := domain.Denotation interpretation.types)
    (β := codomain.Denotation interpretation.types) f fun _ ↦ t ()]
  obtain ⟨next, nextCalls, nextRepresents⟩ := calls_thunk host representation hypothesis.omits
    secondRepresents
  have applied : hypothesis.run f <*> hypothesis.run (t ()) =
      Applicative.map₂ (fun g a ↦ g a) (hypothesis.run f) (hypothesis.run (t ())) := by
    funext r
    change Except.bind (hypothesis.run f r) (fun g ↦ Except.map g (hypothesis.run (t ()) r)) =
      Except.bind (Except.map (fun g a ↦ g a) (hypothesis.run f r))
        fun g ↦ Except.map g (hypothesis.run (t ()) r)
    cases hypothesis.run f r <;> rfl
  rw [applied]
  exact Fiber.agrees_zipWith found
    ((hypothesis.monadic_iff (α := domain.Denotation interpretation.types →
      codomain.Denotation interpretation.types) _ _ f).mp firstRepresents)
    (Fiber.agrees_suspend suspendedFound nextCalls
      ((hypothesis.monadic_iff (α := domain.Denotation interpretation.types) _ _ (t ())).mp
        nextRepresents))
    fun held g other a heldRepresents otherRepresents ↦ by
      obtain ⟨mapped, mappedCalls, mappedRepresents⟩ :=
        heldRepresents .undefined other a [] otherRepresents
      exact ⟨mapped, .closure rfl (.expression (.call (by simp) (by simp) (.identifier rfl)
        (.cons (.identifier rfl) .nil) mappedCalls)), mappedRepresents⟩

end Translator.Correctness.Target.JavaScript.Runtime.Effect
