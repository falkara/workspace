/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.Stream.Defs

import Falkara.Linter
import Mathlib.Data.Stream.Init

/-!
# Stream

The module defines the accumulating map and the scan of a stream, which Mathlib states for lists
alone, and states their prefixes upon a stream that opens with a list, whatever follows the list.
The step gives the output before the state, as {name}`Stream'.corec'` takes them, whereas
`List.mapAccumr` gives the state first.
-/

@[expose] public section

namespace Stream'

universe u

/-- The stream of the outputs that a step gives from a state upon the elements of a stream one after
another, each from the state that the step before gives. -/
@[nolint sourced] -- A candidate for a contribution to Mathlib.
def mapAccum {σ α β : Type u} (step : σ → α → β × σ) (state : σ) (inputs : Stream' α) :
    Stream' β :=
  corec' (fun (current, rest) ↦ ((step current rest.head).1, (step current rest.head).2, rest.tail))
    (state, inputs)

/-- The accumulating map of a stream opens with the output that the step gives from the state upon
the first element and goes on with the accumulating map from the next state upon the rest. -/
theorem mapAccum_eq {σ α β : Type u} (step : σ → α → β × σ) (state : σ) (inputs : Stream' α) :
    mapAccum step state inputs =
      cons (step state inputs.head).1 (mapAccum step (step state inputs.head).2 inputs.tail) :=
  corec'_eq _ _

/-- The stream of a state and of every state that a step gives upon the elements of a stream one
after another. -/
@[nolint sourced] -- A candidate for a contribution to Mathlib.
def scanl {σ α : Type u} (step : σ → α → σ) (state : σ) (inputs : Stream' α) : Stream' σ :=
  corec' (fun (current, rest) ↦ (current, step current rest.head, rest.tail)) (state, inputs)

/-- The scan of a stream opens with the state and goes on with the scan from the state that the
step gives upon the first element upon the rest. -/
theorem scanl_eq {σ α : Type u} (step : σ → α → σ) (state : σ) (inputs : Stream' α) :
    scanl step state inputs = cons state (scanl step (step state inputs.head) inputs.tail) :=
  corec'_eq _ _

/-- The prefix of a scan upon inputs that open with a list, one longer than the list, is the scan
of the list. -/
theorem take_scanl_append {σ α : Type u} (step : σ → α → σ) (state : σ) (inputs : List α)
    (rest : Stream' α) :
    (scanl step state (inputs ++ₛ rest)).take (inputs.length + 1) = inputs.scanl step state := by
  induction inputs generalizing state with
  | nil => rw [scanl_eq, List.scanl_nil]; rfl
  | cons input inputs ih => rw [scanl_eq, List.scanl_cons]; exact congrArg (List.cons _) (ih _)

/-- The prefix of an accumulating map upon inputs that open with a list, as long as the list, is
the same whatever follows the list. -/
theorem take_mapAccum_append {σ α β : Type u} (step : σ → α → β × σ) (state : σ)
    (inputs : List α) (rest other : Stream' α) :
    (mapAccum step state (inputs ++ₛ rest)).take inputs.length =
      (mapAccum step state (inputs ++ₛ other)).take inputs.length := by
  induction inputs generalizing state with
  | nil => rfl
  | cons input inputs ih =>
    rw [mapAccum_eq, mapAccum_eq step state (_ ++ₛ other)]
    exact congrArg (List.cons _) (ih _)

end Stream'
