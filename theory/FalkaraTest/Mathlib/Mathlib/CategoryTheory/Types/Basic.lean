module

public import Falkara.Mathlib.Mathlib.CategoryTheory.Types.Basic

/-!
# Types

The module defines the checks of the functor of binary coproducts with a summand: it maps every
type to the binary coproduct of the summand and the type, and every morphism to the map of the
value of the type in a coproduct, which keeps the value of the summand.

## Implementation Notes

The check of the object is proved by {tactic}`rfl`, as the functor is the functor of the type
constructor {lit}`Sum B` by definition, and the check of a morphism by {tactic}`rfl` at each of the
two summands, as the map of a sum reduces at a value alone.
-/

public section

namespace CategoryTheory

universe u

/-- The functor of binary coproducts with a summand $`B` maps a type $`Y` to the binary coproduct
of the two, $`F(Y) = B + Y`. -/
theorem binaryCoproductFunctor_obj (Summand Y : Type u) :
    (binaryCoproductFunctor Summand).obj Y = (Summand ⊕ Y) :=
  rfl

/-- The functor of binary coproducts with a summand $`B` maps a morphism $`f` to the map that keeps
a value of the summand and applies $`f` to a value of the type, $`F(f) = \mathrm{id}_B + f`. -/
theorem binaryCoproductFunctor_map {Summand X Y : Type u} (f : X ⟶ Y) (value : Summand ⊕ X) :
    (binaryCoproductFunctor Summand).map f value = Sum.map id f value := by
  cases value <;> rfl

end CategoryTheory
