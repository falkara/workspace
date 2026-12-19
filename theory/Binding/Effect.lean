/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Mathlib.CategoryTheory.Functor.Basic
import Translator.Lean.Export.Command

/-!
# Effect

The module gives the names that the binders and the fields of the declarations of the theory take in
the packages of the target Effect, where a package names them otherwise than the theory.

## Implementation Notes

The action of a functor on objects takes the name of an endofunctor, as a functor on types is one,
which Jacobs writes as a mapping of sets to sets, and the type lambda of Effect stands for the
functor as it does in a coalgebra.
-/

name_api CategoryTheory.Functor for effect
  (obj → "Endofunctor")
