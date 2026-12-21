/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Semantics.Term

/-!
# Specification

The module defines the specification that every runtime answers to: a morphism of monads from the
computations of an interpretation to the monad that reads an environment and may fail, which keeps
the value of a computation, the map, the map to a constant value, the application and its two
halves, and the bind, and proves that it keeps the binary map and the prefixes of the streams and of
the resumptions in a monad that a step unfolds.

## Implementation Notes

A runtime means a computation as the computation of the monad that reads an environment and may
fail that the morphism gives it, so the meaning of every runtime is the one monad, and a runtime
differs from another only in how it runs that monad. The morphism keeps every operation of the
class of monads of Lean rather than the value and the bind alone, as the meaning of the operations
takes them in the monad of the interpretation, which need not be lawful.
-/

@[expose] public section

namespace Translator.Correctness

open Core

/-- The specification of a runtime for an interpretation: a morphism of monads from the
computations of the interpretation to the computations that read an environment and may fail. -/
structure Specification (interpretation : Interpretation) where
  /-- The type of the environments. -/
  Environment : Type
  /-- The type of the errors. -/
  Error : Type
  /-- The image of a computation of the interpretation. -/
  run {α : Type} : interpretation.types.monad α → ReaderT Environment (Except Error) α
  /-- The image of a value is the value. -/
  run_pure {α : Type} (a : α) : run (letI := interpretation.monadInstance; pure a) = pure a
  /-- The image of a map is the map of the image. -/
  run_map {α β : Type} (f : α → β) (c : interpretation.types.monad α) :
    run (letI := interpretation.monadInstance; f <$> c) = f <$> run c
  /-- The image of an application is the application of the images. -/
  run_seq {α β : Type} (f : interpretation.types.monad (α → β))
    (c : interpretation.types.monad α) :
    run (letI := interpretation.monadInstance; f <*> c) = run f <*> run c
  /-- The image of a bind is the bind of the images. -/
  run_bind {α β : Type} (c : interpretation.types.monad α) (f : α → interpretation.types.monad β) :
    run (letI := interpretation.monadInstance; c >>= f) = run c >>= fun a ↦ run (f a)
  /-- The image of a map to a constant value is the map of the image to the value. -/
  run_mapConst {α β : Type} (a : α) (c : interpretation.types.monad β) :
    run (letI := interpretation.monadInstance; Functor.mapConst a c) = Functor.mapConst a (run c)
  /-- The image of two computations that give the value of the first are the images that give the
  value of the first. -/
  run_seqLeft {α β : Type} (c : interpretation.types.monad α) (d : interpretation.types.monad β) :
    run (letI := interpretation.monadInstance; c <* d) = run c <* run d
  /-- The image of two computations that give the value of the second are the images that give the
  value of the second. -/
  run_seqRight {α β : Type} (c : interpretation.types.monad α) (d : interpretation.types.monad β) :
    run (letI := interpretation.monadInstance; c *> d) = run c *> run d

variable {interpretation : Interpretation}

/-- The image of the binary map of two computations is the binary map of their images. -/
theorem Specification.run_map₂ (specification : Specification interpretation) {α β γ : Type}
    (f : α → β → γ) (x : interpretation.types.monad α) (y : interpretation.types.monad β) :
    specification.run (letI := interpretation.monadInstance; Applicative.map₂ f x y) =
      Applicative.map₂ f (specification.run x) (specification.run y) := by
  change specification.run (letI := interpretation.monadInstance; f <$> x <*> y) = _
  rw [specification.run_seq, specification.run_map]
  rfl

open Falkara.Simulation

/-- The image of a prefix of an unfold in the monad is the prefix of the unfold of the images. -/
theorem Specification.run_unfold (specification : Specification interpretation) {σ β : Type}
    (step : σ → interpretation.types.monad (β × σ)) (state : σ) (count : ℕ) :
    specification.run
        (letI := interpretation.monadInstance; MonadicStream.unfold step state count) =
      MonadicStream.unfold (fun state ↦ specification.run (step state)) state count := by
  induction count generalizing state with
  | zero => exact specification.run_pure []
  | succ count inductionHypothesis =>
    simp only [MonadicStream.unfold, specification.run_bind, specification.run_map,
      inductionHypothesis]

/-- The image of a prefix of an unfold in the monad until the step gives none is the prefix of the
unfold of the images. -/
theorem Specification.run_unfoldOption (specification : Specification interpretation)
    {σ β : Type} (step : σ → interpretation.types.monad (Option (β × σ))) (state : σ)
    (count : ℕ) :
    specification.run
        (letI := interpretation.monadInstance; MonadicStream.unfoldOption step state count) =
      MonadicStream.unfoldOption (fun state ↦ specification.run (step state)) state count := by
  induction count generalizing state with
  | zero => exact specification.run_pure []
  | succ count inductionHypothesis =>
    simp only [MonadicStream.unfoldOption, specification.run_bind]
    congr 1
    funext given
    cases given with
    | none => exact specification.run_pure []
    | some pair => simp only [specification.run_map, inductionHypothesis]

/-- The image of a prefix of an accumulating map in the monad is the prefix of the accumulating map
of the images. -/
theorem Specification.run_mapAccum (specification : Specification interpretation)
    {σ α β : Type} (step : σ → α → interpretation.types.monad (β × σ)) (state : σ)
    (inputs : Stream' α) (count : ℕ) :
    specification.run
        (letI := interpretation.monadInstance; MonadicStream.mapAccum step state inputs count) =
      MonadicStream.mapAccum (fun state input ↦ specification.run (step state input)) state inputs
        count := by
  simp only [MonadicStream.mapAccum, specification.run_unfold, specification.run_map]

/-- The image of a prefix of a scan in the monad is the prefix of the scan of the images. -/
theorem Specification.run_scan (specification : Specification interpretation) {σ α : Type}
    (step : σ → α → interpretation.types.monad σ) (state : σ) (inputs : Stream' α) (count : ℕ) :
    specification.run
        (letI := interpretation.monadInstance; MonadicStream.scan step state inputs count) =
      MonadicStream.scan (fun state input ↦ specification.run (step state input)) state inputs
        count := by
  induction count generalizing state inputs with
  | zero => exact specification.run_pure []
  | succ count inductionHypothesis =>
    cases count with
    | zero => exact specification.run_pure [state]
    | succ count =>
      simp only [MonadicStream.scan, specification.run_bind, specification.run_map,
        inductionHypothesis]

/-- The image of a prefix of an unfold of a resumption in the monad is the prefix of the unfold of
the images. -/
theorem Specification.run_unfoldResumption (specification : Specification interpretation)
    {σ α β : Type} (step : σ → interpretation.types.monad (β ⊕ (α × σ))) (state : σ)
    (count : ℕ) :
    specification.run
        (letI := interpretation.monadInstance; MonadicResumption.unfold step state count) =
      MonadicResumption.unfold (fun state ↦ specification.run (step state)) state count := by
  induction count generalizing state with
  | zero => exact specification.run_pure ([], none)
  | succ count inductionHypothesis =>
    simp only [MonadicResumption.unfold, specification.run_bind]
    congr 1
    funext given
    cases given with
    | inl result => exact specification.run_pure ([], some result)
    | inr next => simp only [specification.run_map, inductionHypothesis]

end Translator.Correctness
