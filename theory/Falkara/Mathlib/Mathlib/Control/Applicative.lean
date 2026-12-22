/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Falkara.Linter

/-!
# Applicative

The module defines the binary map of an applicative functor, which Mathlib states for the options
alone, `Option.map₂`: the {lit}`liftA2` of Haskell.
-/

@[expose] public section

universe u v

/-- The computation that runs two computations one after another and gives the value that a
function gives at their values. -/
@[nolint sourced] -- A candidate for a contribution to Mathlib.
def Applicative.map₂ {m : Type u → Type v} [Applicative m] {α β γ : Type u} (f : α → β → γ)
    (a : m α) (b : m β) : m γ :=
  f <$> a <*> b
