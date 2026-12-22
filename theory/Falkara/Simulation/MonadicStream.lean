/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Mathlib.Mathlib.Data.Stream.Defs
public import Mathlib.Data.Seq.Defs

import Falkara.Linter
import Mathlib.Algebra.Group.Nat.Defs
import Mathlib.Control.Basic
import Mathlib.Tactic.Bound.Init
import Mathlib.Tactic.Finiteness.Attr

/-!
# Monadic Stream

The module defines the streams in a monad, whose elements come one computation of the monad after
another, with their unfolds, their accumulating maps, their scans, and their maps. In the identity
monad, every prefix of each is the prefix of the stream or the sequence of Mathlib that the same
step gives.

## Implementation Notes

Mathlib states no stream in a monad that its lemmas reach, as `Stream'.WSeq` and {name}`Computation`
model partiality alone. The module states a stream in a monad by the computations of its prefixes,
the finite traces that Jacobs gives a coalgebra of a functor in a monad. The combinators keep a
prefix a part of every longer one, which a function of the counts need not.
-/

@[expose] public section

namespace Falkara.Simulation

universe u

/-- A stream in a monad, by the computations that give its prefixes: the first elements of the
stream at every count, as many as the count. -/
@[nolint sourced] -- Mathlib states no stream in a monad that its lemmas reach.
def MonadicStream (m : Type u → Type u) (α : Type u) : Type u := ℕ → m (List α)

namespace MonadicStream

variable {m : Type u → Type u} [Monad m] [LawfulMonad m]

/-- The stream in a monad of the first components of the pairs that a step gives from a seed on,
each from the second component of the pair before. -/
@[nolint sourced] -- Generalizes Stream'.corec' of Mathlib to a monad.
def unfold {σ β : Type u} (step : σ → m (β × σ)) : σ → MonadicStream m β
  | _, 0 => pure []
  | state, count + 1 =>
    step state >>= fun result ↦ (fun rest ↦ result.1 :: rest) <$> unfold step result.2 count

/-- The stream in a monad of the first components of the pairs that a step gives from a seed on,
each from the second component of the pair before, until the step gives none. -/
@[nolint sourced] -- Generalizes Stream'.Seq.corec of Mathlib to a monad.
def unfoldOption {σ β : Type u} (step : σ → m (Option (β × σ))) : σ → MonadicStream m β
  | _, 0 => pure []
  | state, count + 1 =>
    step state >>= fun
      | none => pure []
      | some result => (fun rest ↦ result.1 :: rest) <$> unfoldOption step result.2 count

/-- The stream in a monad of the outputs that a step gives from a state upon the elements of a
stream one after another, each from the state that the step before gives. -/
@[nolint sourced] -- Generalizes the accumulating map of a stream to a monad.
def mapAccum {σ α β : Type u} (step : σ → α → m (β × σ)) (state : σ) (inputs : Stream' α) :
    MonadicStream m β :=
  unfold (fun (current, rest) ↦
    (fun (result : β × σ) ↦ (result.1, result.2, rest.tail)) <$> step current rest.head)
    (state, inputs)

/-- The stream in a monad of a state and of every state that a step gives upon the elements of a
stream one after another, the state before any computation of the step. -/
@[nolint sourced] -- Generalizes the scan of a stream to a monad.
def scan {σ α : Type u} (step : σ → α → m σ) : σ → Stream' α → MonadicStream m σ
  | _, _, 0 => pure []
  | state, _, 1 => pure [state]
  | state, inputs, count + 2 =>
    step state inputs.head >>= fun next ↦
      (fun rest ↦ state :: rest) <$> scan step next inputs.tail (count + 1)

/-- The stream in a monad of the values that a function gives at the elements of a stream in the
monad. -/
@[nolint sourced] -- Generalizes Stream'.map of Mathlib to a monad.
def map {α β : Type u} (f : α → β) (stream : MonadicStream m α) : MonadicStream m β :=
  fun count ↦ List.map f <$> stream count

/-- In the identity monad, every prefix of an unfold is the prefix of the stream that the step
gives. -/
theorem unfold_id {σ β : Type u} (step : σ → β × σ) (state : σ) (count : ℕ) :
    unfold (m := Id) step state count = (Stream'.corec' step state).take count := by
  induction count generalizing state with
  | zero => rfl
  | succ count ih => rw [Stream'.corec'_eq]; exact congrArg _ (ih _)

/-- In the identity monad, every prefix of an unfold until the step gives none is the prefix of the
sequence that the step gives. -/
theorem unfoldOption_id {σ β : Type u} (step : σ → Option (β × σ)) (state : σ) (count : ℕ) :
    unfoldOption (m := Id) step state count = (Stream'.Seq.corec step state).take count := by
  induction count generalizing state with
  | zero => rfl
  | succ count ih =>
    rw [unfoldOption, Stream'.Seq.take, Stream'.Seq.corec_eq]
    rcases step state with _ | next
    exacts [rfl, congrArg _ (ih _)]

/-- In the identity monad, every prefix of an accumulating map is the prefix of the accumulating
map of the stream. -/
theorem mapAccum_id {σ α β : Type u} (step : σ → α → β × σ) (state : σ) (inputs : Stream' α)
    (count : ℕ) :
    mapAccum (m := Id) step state inputs count = (Stream'.mapAccum step state inputs).take count :=
  unfold_id _ _ _

/-- In the identity monad, every prefix of a scan is the prefix of the scan of the stream. -/
theorem scan_id {σ α : Type u} (step : σ → α → σ) (state : σ) (inputs : Stream' α) (count : ℕ) :
    scan (m := Id) step state inputs count = (Stream'.scanl step state inputs).take count := by
  induction count generalizing state inputs with
  | zero => rfl
  | succ count ih =>
    rw [Stream'.scanl_eq]
    cases count
    exacts [rfl, congrArg _ (ih _ _)]

/-- The map of a stream in a monad by the identity function is the stream. -/
theorem map_id {α : Type u} (stream : MonadicStream m α) (count : ℕ) :
    map id stream count = stream count := by
  simp [map]

/-- Two maps of a stream in a monad are the map of their composite. -/
theorem map_map {α β γ : Type u} (f : β → γ) (g : α → β) (stream : MonadicStream m α)
    (count : ℕ) : map f (map g stream) count = map (f ∘ g) stream count := by
  simp [map, Functor.map_map]

/-- Where a map of the states takes one step to another and a function takes its outputs to those of
the other, the function takes the unfold of the one to that of the other. -/
theorem unfold_map {σ τ β γ : Type u} {step : σ → m (β × σ)} {mapped : τ → m (γ × τ)} (g : σ → τ)
    (f : β → γ)
    (h : ∀ state, mapped (g state) = (fun result ↦ (f result.1, g result.2)) <$> step state)
    (state : σ) (count : ℕ) : unfold mapped (g state) count = map f (unfold step state) count := by
  induction count generalizing state with
  | zero => simp [unfold, map]
  | succ count ih => simp [unfold, map, ih, h, map_bind, bind_map_left, Functor.map_map]

/-- Where a function takes the outputs of one step to those of another, until either gives none, it
takes the unfold of the one to that of the other. -/
theorem unfoldOption_map {σ β γ : Type u} {step : σ → m (Option (β × σ))}
    {mapped : σ → m (Option (γ × σ))} (f : β → γ)
    (h : ∀ state, mapped state = Option.map (fun result ↦ (f result.1, result.2)) <$> step state)
    (state : σ) (count : ℕ) :
    unfoldOption mapped state count = map f (unfoldOption step state) count := by
  induction count generalizing state with
  | zero => simp [unfoldOption, map]
  | succ count ih =>
    simp only [unfoldOption, map, h, map_bind, bind_map_left]
    congr! 2 with result
    cases result <;> simp [ih, map, Functor.map_map]

/-- The accumulating map opens with the step upon the first input and goes on with the accumulating
map from the next state upon the rest. -/
theorem mapAccum_succ {σ α β : Type u} (step : σ → α → m (β × σ)) (state : σ)
    (inputs : Stream' α) (count : ℕ) :
    mapAccum step state inputs (count + 1) =
      step state inputs.head >>= fun result ↦
        (fun rest ↦ result.1 :: rest) <$> mapAccum step result.2 inputs.tail count := by
  simp only [mapAccum, unfold, bind_map_left]

/-- Where a map of the states and a map of the inputs take one step to another and a function takes
its outputs to those of the other, the function takes the accumulating map of the one upon the
mapped inputs to that of the other. -/
theorem mapAccum_map {σ τ α β γ δ : Type u} {step : σ → α → m (β × σ)}
    {mapped : τ → γ → m (δ × τ)} (g : σ → τ) (k : γ → α) (f : β → δ)
    (h : ∀ state input,
      mapped (g state) input = (fun result ↦ (f result.1, g result.2)) <$> step state (k input))
    (state : σ) (inputs : Stream' γ) (count : ℕ) :
    mapAccum mapped (g state) inputs count = map f (mapAccum step state (inputs.map k)) count := by
  induction count generalizing state inputs with
  | zero => simp [mapAccum, unfold, map]
  | succ count ih =>
    simp only [mapAccum_succ, map, ih, h, map_bind, bind_map_left, Functor.map_map]
    rfl

/-- The accumulating map of a step that reads no input is the unfold of the step. -/
theorem mapAccum_eq_unfold {σ α β : Type u} (step : σ → m (β × σ)) (state : σ)
    (inputs : Stream' α) (count : ℕ) :
    mapAccum (fun current (_ : α) ↦ step current) state inputs count = unfold step state count := by
  refine .symm <| (unfold_map Prod.fst id (fun _ ↦ ?_) (state, inputs) count).trans (map_id _ _)
  rw [Functor.map_map]
  exact (id_map _).symm

omit [LawfulMonad m] in
/-- The scan of the step that maps its inputs is the scan of the mapped inputs. -/
theorem scan_inputs_map {σ α γ : Type u} (step : σ → α → m σ) (f : γ → α) (state : σ)
    (inputs : Stream' γ) (count : ℕ) :
    scan (fun current input ↦ step current (f input)) state inputs count =
      scan step state (inputs.map f) count := by
  induction count generalizing state inputs with
  | zero => rfl
  | succ count ih =>
    cases count
    exacts [rfl, congrArg _ (funext fun _ ↦ congrArg _ (ih _ _))]

/-- The accumulating map of the step that gives a function of the state it leaves is the map of the
scan that is one longer, without its last element. -/
theorem mapAccum_eq_dropLast_scan {σ α β : Type u} (step : σ → α → m σ) (f : σ → β) (state : σ)
    (inputs : Stream' α) (count : ℕ) :
    mapAccum (fun current input ↦ (fun next ↦ (f current, next)) <$> step current input) state
      inputs count = List.dropLast <$> map f (scan step state inputs) (count + 1) := by
  induction count generalizing state inputs with
  | zero => simp [mapAccum, unfold, scan, map]
  | succ count ih =>
    simp only [mapAccum_succ, bind_map_left, ih, map, scan, map_bind, Functor.map_map]
    congr! 2 with next
    cases count <;> simp [scan, Functor.map_map, List.dropLast]

end MonadicStream

end Falkara.Simulation
