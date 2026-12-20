/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Mathlib.CategoryTheory.Endofunctor.Algebra
import Translator.Lean.Export.Command

/-!
# Effect

The module gives the names that the binders and the fields of the declarations of the theory take in
the packages of the target Effect, where a package names them otherwise than the theory.

## Implementation Notes

The action of a functor on objects takes the name of an endofunctor, as a functor on types is one,
which Jacobs writes as a mapping of sets to sets, and the type lambda of Effect stands for the
functor as it does in a coalgebra.

The two functors of a composite take their names from their order, as Mathlib states that the
composite applies the functor {lit}`F` first and then the functor {lit}`G`. The type that the
curried functor of constant functors maps takes the name of a constant, as Jacobs calls the functor
that maps every set to the same set a constant functor.

The carrier and the structure morphism of a coalgebra take the names of the state space and of the
coalgebra structure, as Jacobs names them.
-/

name_api CategoryTheory.Functor for effect
  (obj → "Endofunctor")

name_api CategoryTheory.Functor.comp for effect
  (F → "FirstEndofunctor")
  (G → "SecondEndofunctor")

name_api CategoryTheory.Functor.const for effect
  (X → "Constant")

name_api CategoryTheory.Endofunctor.Coalgebra for effect
  (F → "Endofunctor")
  (V → "State")
  (str → "structure")
