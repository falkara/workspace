/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.CategoryTheory.Types.Basic
public import Mathlib.Control.Basic

/-!
# Types

The module defines the functor of binary coproducts with a summand, which maps every type $`Y` to
the binary coproduct $`B + Y`. Mathlib states the binary coproducts of types as colimits and gives
no functor of them on types.
-/

public section

namespace CategoryTheory

universe u

/-- The functor of binary coproducts with a summand $`B`, which maps every type $`Y` to the
binary coproduct $`B + Y`.

{name}`CategoryTheory.ofTypeFunctor` -/
abbrev binaryCoproductFunctor (Summand : Type u) : Type u ⥤ Type u :=
  ofTypeFunctor (Sum Summand)

end CategoryTheory
