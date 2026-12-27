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
# TryCatch

The module proves, under the hypothesis of the runtime of plain objects, the assumption of the
handling of the failure of a computation, which the rule writes as the function of the environment
that runs the computation and, where it fails, the computation that the handler gives at its error.

## Implementation Notes

The hypothesis gives the image of {name}`MonadExcept.tryCatch` as the handling of the failure of the
image, whose handler the proof takes at the one error that the object of the failure holds, so the
handler of the program runs at an error that a value represents alone.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Plain

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the handling of the failure of a computation writes the function of the environment
that runs the computation and, where it fails, the computation that the handler gives at its error,
so its assumption holds under the hypothesis. -/
theorem assumption_computationTryCatch (hypothesis : Hypothesis host representation) :
    Assumption .plain host representation .computationTryCatch := by
  intro errorType failing failure item environment computation handler c h expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  refine ⟨_, evaluates_callArrow (.cons firstEvaluates (.cons secondEvaluates .nil)) rfl
    (.expression .arrow), ?_⟩
  obtain ⟨k, handled, handles⟩ :=
    hypothesis.run_tryCatch (α := item.Denotation interpretation.types) failure c h
  change representation.monadic _ _ (letI := failing; tryCatch c h)
  rw [hypothesis.monadic_iff, handled]
  have firstRuns := (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    c).mp firstRepresents
  intro this argument r rest environmentRepresents
  obtain ⟨outcome, calls, gives⟩ := firstRuns .undefined argument r [] environmentRepresents
  have evaluated : EvaluatesAll host (("environment", argument) :: ("handler", second) ::
      ("computation", first) :: environment)
      [.call (.identifier "computation") [.identifier "environment"]] [outcome] :=
    .cons (.call (by simp) (by simp) (.identifier rfl) (.cons (.identifier rfl) .nil) calls) .nil
  have caught : (tryCatchThe hypothesis.Error (hypothesis.run c) k : ReaderT _ (Except _) _) r =
      Except.tryCatch (hypothesis.run c r) fun raised ↦ k raised r := rfl
  rw [caught]
  generalize hypothesis.run c r = o at gives ⊢
  cases o with
  | ok a =>
    obtain ⟨properties, rfl, tagged, success⟩ := gives
    exact ⟨_, .closure rfl (.expression (evaluates_callArrow evaluated rfl (.expression
      (.conditionalFalse (.compare (.member (.identifier rfl) tagged) .literal rfl)
        (.identifier rfl))))), properties, rfl, tagged, success⟩
  | error raised =>
    obtain ⟨properties, rfl, tagged, held, property, represents⟩ := gives
    obtain ⟨e, errorRepresents, handledAt⟩ := handles held raised represents
    obtain ⟨next, nextCalls, nextRepresents⟩ :=
      secondRepresents .undefined held e [] errorRepresents
    obtain ⟨final, finalCalls, finalGives⟩ :=
      (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _ (h e)).mp
        nextRepresents .undefined argument r [] environmentRepresents
    refine ⟨final, .closure rfl (.expression (evaluates_callArrow evaluated rfl (.expression
      (.conditionalTrue (.compare (.member (.identifier rfl) tagged) .literal rfl)
        (.call (by simp) (by simp) (.call (by simp) (by simp) (.identifier rfl)
          (.cons (.member (.identifier rfl) property) .nil) nextCalls)
          (.cons (.identifier rfl) .nil) finalCalls))))), ?_⟩
    change Outcome _ _ final (k raised r)
    rw [handledAt]
    exact finalGives

end Translator.Correctness.Target.JavaScript.Runtime.Plain
