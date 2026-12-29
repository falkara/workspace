/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Falkara.Mathlib.Mathlib.CategoryTheory.Types.Basic
import Mathlib.CategoryTheory.Limits.Types.Products
import Translator.Source.Lean.Export.Command

/-!
# Descriptions

The module describes the functors of Mathlib that a design may choose and that neither an item of
the catalog nor the theory describes: their documentation, the name that the packages export them
by, and the names of the fields of the pair that the functor of binary products gives.

## Implementation Notes

A description chooses nothing: a design alone says which of the functors a library exports and from
which module. The names of the fields make the pair a record in the core, so they belong to the
theory that the reading knows, as a record of one library that is a pair in another would give one
function two cores.
-/

describe_api CategoryTheory.Limits.Types.binaryProductFunctor
  r"A functor of binary products, which maps every type to its binary product with the factor."
  (Prod → "Product"
    r"A binary product of an output and the next state, which a coalgebra of the functor gives
    from every state.")
  (fst → "output"
    r"The output that the coalgebra gives from the state.")
  (snd → "next"
    r"The state that follows the state.")

describe_api CategoryTheory.binaryCoproductFunctor
  r"A functor of binary coproducts, which maps every type to its binary coproduct with the
  summand."

describe_api CategoryTheory.coyoneda as "exponentFunctor"
  r"An exponent functor, which maps every type to the functions from the exponent into the type."
