/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Translator.Lean.Export.Command
import Mathlib.CategoryTheory.Functor.Const

/-!
# Functor

The module gives the identity functor, the composition of functors, and the curried functor of
constant functors of {module}`Mathlib.CategoryTheory.Functor.Const`, which the translator writes as
TypeScript, their names and their comments there. The functor itself takes its export from its item
of the catalog.

## Implementation Notes

The identity functor takes in TypeScript the type lambda {lit}`Functor.Id`, which every kind of
system takes as the default of its monad, as the functor of the identity monad {name}`Id` of Lean
maps every type to itself, so that a system without effects writes its steps as values alone.

The two functors of a composite take the type parameters {lit}`FirstEndofunctor` and
{lit}`SecondEndofunctor` in TypeScript, as Mathlib states that the composite applies the functor
{lit}`F` first and then the functor {lit}`G`. The type that the curried functor of constant
functors maps takes the type parameter {lit}`Constant`, as Jacobs calls the functor that maps every
set to the same set a constant functor. The composite and the curried functor take documentation
comments of their own in TypeScript, which writes them as types, whose comments open with an
article and name the endofunctors and the constant as the type parameters do.
-/

export_api CategoryTheory.Functor.id
  r"An identity functor, which maps every type to itself."
  instance
    r"Gives the instance of the identity functor."

export_api CategoryTheory.Functor.comp
  r"A composite of two endofunctors, which applies the first endofunctor and then the second
  endofunctor."
  (F → "FirstEndofunctor")
  (G → "SecondEndofunctor")
  instance
    r"Gives the instance of a composite from the instances of its two endofunctors."

export_api CategoryTheory.Functor.const
  r"A constant functor, which maps every type to the constant."
  (X → "Constant")
  instance
    r"Gives the instance of a constant functor."
