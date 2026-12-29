/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Effect.MapConst
import all Translator.Target.JavaScript.Runtime
import all Translator.Target.JavaScript.Template

/-!
# MapConst

The module proves, under the hypothesis of the runtime Effect, the assumption of the map of a
computation to a constant value, which the rule writes by {lit}`Effect.as`.

## Implementation Notes

The hypothesis gives the effect of {lit}`Effect.as` at the computation and the value and the image
of {name}`Functor.mapConst` by the specification of the runtime, and the model of the fiber tells
that the effect agrees with the image.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript.Runtime.Effect

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} {host : Host}
  {representation : Representation interpretation}

/-- The rule of the map of a computation to a constant value writes {lit}`Effect.as`, so its
assumption holds where the host runs the model of the fiber. -/
theorem assumption_monadMapConst (hypothesis : Hypothesis host representation) :
    Assumption .effect host representation .monadMapConst := by
  intro item discarded environment value computation x c expression
    ⟨first, firstEvaluates, firstRepresents⟩ ⟨second, secondEvaluates, secondRepresents⟩
    ⟨template, trust, ruled, instantiated⟩
  simp only [JavaScript.Runtime.rule] at ruled
  obtain ⟨rfl, rfl⟩ := ruled
  cases instantiated
  obtain ⟨effect, calls, found⟩ := hypothesis.as second first
  refine ⟨effect, .call (by simp) (by simp) .symbol
    (.cons secondEvaluates (.cons firstEvaluates .nil)) calls, ?_⟩
  refine (hypothesis.monadic_iff (α := item.Denotation interpretation.types) _ _
    (letI := interpretation.monadInstance; Functor.mapConst x c)).mpr ?_
  rw [hypothesis.isMonadHom.map_mapConst (α := item.Denotation interpretation.types)
    (β := discarded.Denotation interpretation.types) x c]
  exact Fiber.agrees_as found
    ((hypothesis.monadic_iff (α := discarded.Denotation interpretation.types) _ _ c).mp
      secondRepresents) firstRepresents

end Translator.Correctness.Target.JavaScript.Runtime.Effect
