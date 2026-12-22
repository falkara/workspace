/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.PFunctor.Univariate.M
public import Mathlib.Data.Seq.Defs

import Falkara.Linter
import Falkara.Mathlib.Mathlib.Data.Seq.Basic

/-!
# Resumption

The module defines the resumptions, the finite or infinite sequences of outputs that end in a
result where they end, the resumption that a step unfolds from a seed, its step, its prefix at a
count of steps, and its outputs, the sequence that forgets its result.

## Implementation Notes

Mathlib constructs the final coalgebra of every polynomial functor as {name}`PFunctor.M`, whose
shapes are here the results and the outputs, with no position at a result and one at an output. The
module states its corecursor and its step for this functor, so that no other module names
{name}`PFunctor.M`.
-/

@[expose] public section

namespace Falkara.Simulation

universe u

/-- The polynomial functor that gives either a result or an output and a next state.

{name}`PFunctor` -/
def resumptionFunctor (α β : Type u) : PFunctor.{u, u} :=
  ⟨β ⊕ α, fun shape ↦ Sum.elim (fun _ ↦ PEmpty) (fun _ ↦ PUnit) shape⟩

/-- A resumption, a finite or an infinite sequence of outputs that ends in a result where it ends:
the final coalgebra of the functor that gives either a result or an output and a next state.

{name}`PFunctor.M` -/
def Resumption (α β : Type u) : Type u :=
  PFunctor.M (resumptionFunctor α β)

namespace Resumption

variable {α β σ : Type u}

/-- The resumption of the outputs that a step gives from a seed on, each from the state that the
step before gives, which ends with the result that a step gives.

{name}`PFunctor.M.corec` -/
def corec (step : σ → β ⊕ (α × σ)) (state : σ) : Resumption α β :=
  PFunctor.M.corec (fun current ↦
    match step current with
    | .inl result => (⟨.inl result, PEmpty.elim⟩ : resumptionFunctor α β σ)
    | .inr (output, next) => ⟨.inr output, fun _ ↦ next⟩) state

/-- The step of a resumption: its result, or its first output and the rest of it.

{name}`PFunctor.M.dest` -/
def destruct (resumption : Resumption α β) : β ⊕ (α × Resumption α β) :=
  match PFunctor.M.dest resumption with
  | ⟨.inl result, _⟩ => .inl result
  | ⟨.inr output, rest⟩ => .inr (output, rest PUnit.unit)

/-- The prefix of a resumption at a count of steps: the first outputs, at most as many as the
count, and the result where the resumption reaches it within the count. -/
@[nolint sourced] -- Mathlib states no prefix of a resumption as a list and a result.
def take : ℕ → Resumption α β → List α × Option β
  | 0, _ => ([], none)
  | count + 1, resumption =>
    match resumption.destruct with
    | .inl result => ([], some result)
    | .inr (output, rest) => (take count rest).map (output :: ·) id

/-- The step of the resumption that a step unfolds is the step that the step gives at the seed, with
the resumption unfolded from the next state.

{name}`PFunctor.M.dest_corec` -/
theorem destruct_corec (step : σ → β ⊕ (α × σ)) (state : σ) :
    (corec step state).destruct =
      (fun (next : α × σ) ↦ (next.1, corec step next.2)) <$> step state := by
  unfold destruct corec
  rw [PFunctor.M.dest_corec]
  rcases step state with result | ⟨output, next⟩ <;> rfl

/-- The outputs of a resumption, the sequence that forgets its result.

{name}`Stream'.Seq.corec` -/
def outputs (resumption : Resumption α β) : Stream'.Seq α :=
  Stream'.Seq.corec (fun current ↦ current.destruct.getRight?) resumption

/-- The outputs of the resumption that a step unfolds are the sequence that the step unfolds once
it forgets its result. -/
theorem outputs_corec (step : σ → β ⊕ (α × σ)) (state : σ) :
    (corec step state).outputs =
      Stream'.Seq.corec (fun current ↦ (step current).getRight?) state := by
  refine (Stream'.Seq.corec_unique (fun state ↦ (corec step state).outputs) (fun state ↦ ?_)
    state).symm
  rw [outputs, Stream'.Seq.corec_eq, destruct_corec]
  cases step state <;> rfl

end Resumption

end Falkara.Simulation
