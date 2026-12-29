/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Cslib.Foundations.Control.Monad.IsMonadHom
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

attribute [scoped instance] Interpretation.monadInstance

/-- The specification of a runtime for an interpretation: a morphism of monads from the
computations of the interpretation to the computations that read an environment and may fail. -/
structure Specification (interpretation : Interpretation) where
  /-- The type of the environments. -/
  Environment : Type
  /-- The type of the errors. -/
  Error : Type
  /-- The image of a computation of the interpretation. -/
  run {α : Type} : interpretation.types.monad α → ReaderT Environment (Except Error) α
  /-- The image is a morphism of monads.

  {name}`Cslib.IsMonadHom` -/
  isMonadHom : Cslib.IsMonadHom interpretation.types.monad (ReaderT Environment (Except Error)) run

variable {interpretation : Interpretation}

/-- The image of the binary map of two computations is the binary map of their images. -/
theorem Specification.run_map₂ (specification : Specification interpretation) {α β γ : Type}
    (f : α → β → γ) (x : interpretation.types.monad α) (y : interpretation.types.monad β) :
    specification.run (letI := interpretation.monadInstance; Applicative.map₂ f x y) =
      Applicative.map₂ f (specification.run x) (specification.run y) := by
  change specification.run (letI := interpretation.monadInstance; f <$> x <*> y) = _
  rw [specification.isMonadHom.map_seq, specification.isMonadHom.map_map]
  rfl

open Falkara.Simulation

/-- The image of a prefix of an unfold in the monad is the prefix of the unfold of the images. -/
theorem Specification.run_unfold (specification : Specification interpretation) {σ β : Type}
    (step : σ → interpretation.types.monad (β × σ)) (state : σ) (count : ℕ) :
    specification.run
        (letI := interpretation.monadInstance; MonadicStream.unfold step state count) =
      MonadicStream.unfold (fun state ↦ specification.run (step state)) state count := by
  induction count generalizing state with
  | zero => exact specification.isMonadHom.map_pure []
  | succ count inductionHypothesis =>
    simp only [MonadicStream.unfold, specification.isMonadHom.map_bind,
      specification.isMonadHom.map_map, inductionHypothesis]

/-- The image of a prefix of an unfold in the monad until the step gives none is the prefix of the
unfold of the images. -/
theorem Specification.run_unfoldOption (specification : Specification interpretation)
    {σ β : Type} (step : σ → interpretation.types.monad (Option (β × σ))) (state : σ)
    (count : ℕ) :
    specification.run
        (letI := interpretation.monadInstance; MonadicStream.unfoldOption step state count) =
      MonadicStream.unfoldOption (fun state ↦ specification.run (step state)) state count := by
  induction count generalizing state with
  | zero => exact specification.isMonadHom.map_pure []
  | succ count inductionHypothesis =>
    simp only [MonadicStream.unfoldOption, specification.isMonadHom.map_bind]
    congr 1
    funext given
    cases given with
    | none => exact specification.isMonadHom.map_pure []
    | some pair => simp only [specification.isMonadHom.map_map, inductionHypothesis]

/-- The image of a prefix of an accumulating map in the monad is the prefix of the accumulating map
of the images. -/
theorem Specification.run_mapAccum (specification : Specification interpretation)
    {σ α β : Type} (step : σ → α → interpretation.types.monad (β × σ)) (state : σ)
    (inputs : Stream' α) (count : ℕ) :
    specification.run
        (letI := interpretation.monadInstance; MonadicStream.mapAccum step state inputs count) =
      MonadicStream.mapAccum (fun state input ↦ specification.run (step state input)) state inputs
        count := by
  simp only [MonadicStream.mapAccum, specification.run_unfold, specification.isMonadHom.map_map]

/-- The image of a prefix of a scan in the monad is the prefix of the scan of the images. -/
theorem Specification.run_scan (specification : Specification interpretation) {σ α : Type}
    (step : σ → α → interpretation.types.monad σ) (state : σ) (inputs : Stream' α) (count : ℕ) :
    specification.run
        (letI := interpretation.monadInstance; MonadicStream.scan step state inputs count) =
      MonadicStream.scan (fun state input ↦ specification.run (step state input)) state inputs
        count := by
  induction count generalizing state inputs with
  | zero => exact specification.isMonadHom.map_pure []
  | succ count inductionHypothesis =>
    cases count with
    | zero => exact specification.isMonadHom.map_pure [state]
    | succ count =>
      simp only [MonadicStream.scan, specification.isMonadHom.map_bind,
        specification.isMonadHom.map_map, inductionHypothesis]

/-- The image of a prefix of an unfold of a resumption in the monad is the prefix of the unfold of
the images. -/
theorem Specification.run_unfoldResumption (specification : Specification interpretation)
    {σ α β : Type} (step : σ → interpretation.types.monad (β ⊕ (α × σ))) (state : σ)
    (count : ℕ) :
    specification.run
        (letI := interpretation.monadInstance; MonadicResumption.unfold step state count) =
      MonadicResumption.unfold (fun state ↦ specification.run (step state)) state count := by
  induction count generalizing state with
  | zero => exact specification.isMonadHom.map_pure ([], none)
  | succ count inductionHypothesis =>
    simp only [MonadicResumption.unfold, specification.isMonadHom.map_bind]
    congr 1
    funext given
    cases given with
    | inl result => exact specification.isMonadHom.map_pure ([], some result)
    | inr next => simp only [specification.isMonadHom.map_map, inductionHypothesis]

end Translator.Correctness
