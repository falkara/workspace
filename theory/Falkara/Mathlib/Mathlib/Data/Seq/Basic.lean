/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.Seq.Defs

import Mathlib.Data.Seq.Basic

/-!
# Sequence

The module states that the corecursor of the sequences is the one map that a step determines, and
the map of its sequence, both candidates for a contribution to Mathlib.
-/

public section

namespace Stream'.Seq

universe u

variable {σ α β : Type u}

/-- Every map from the seeds to the sequences that opens and goes on as a step gives is the sequence
that the step unfolds. -/
theorem corec_unique {step : σ → Option (α × σ)} (f : σ → Seq α)
    (h : ∀ state, (f state).destruct = omap f (step state)) (state : σ) :
    corec step state = f state := by
  refine eq_of_bisim (fun first second ↦ ∃ state, first = corec step state ∧ second = f state) ?_
    ⟨state, rfl, rfl⟩
  rintro _ _ ⟨state, rfl, rfl⟩
  rw [corec_eq, h]
  rcases step state with _ | next
  exacts [trivial, ⟨rfl, _, rfl, rfl⟩]

/-- The map of the sequence that a step unfolds is the sequence that the step with its outputs
mapped unfolds. -/
theorem map_corec (step : σ → Option (α × σ)) (f : α → β) (state : σ) :
    (corec step state).map f =
      corec (fun state ↦ (step state).map fun next ↦ (f next.1, next.2)) state := by
  refine (corec_unique (fun state ↦ (corec step state).map f) (fun state ↦ ?_) state).symm
  rcases h : step state with _ | next
  · rw [corec_nil _ _ h, map_nil]; rfl
  · rw [corec_cons h, map_cons, destruct_cons]; rfl

end Stream'.Seq
