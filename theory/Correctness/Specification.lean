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
the value of a computation, the map, the application, and the bind, and proves that it keeps the
binary map.

## Implementation Notes

A runtime means a computation as the computation of the monad that reads an environment and may
fail that the morphism gives it, so the meaning of every runtime is the one monad, and a runtime
differs from another only in how it runs that monad. The morphism keeps the map and the application
as well as the bind, as the meaning of the operations of a monad takes them in the monad of the
interpretation, which need not be lawful.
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

variable {interpretation : Interpretation}

/-- The image of the binary map of two computations is the binary map of their images. -/
theorem Specification.run_map₂ (specification : Specification interpretation) {α β γ : Type}
    (f : α → β → γ) (x : interpretation.types.monad α) (y : interpretation.types.monad β) :
    specification.run (letI := interpretation.monadInstance; Applicative.map₂ f x y) =
      Applicative.map₂ f (specification.run x) (specification.run y) := by
  change specification.run (letI := interpretation.monadInstance; f <$> x <*> y) = _
  rw [specification.run_seq, specification.run_map]
  rfl

end Translator.Correctness
