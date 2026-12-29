/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Aesop.BuiltinRules
import Falkara.Simulation.Resumption
import Mathlib.CategoryTheory.Types.Basic
import Mathlib.Data.Rat.Floor
import Translator.Source.Lean.Rule.Command

/-!
# Structural

The module lists the rules by which a translator reads the constants of Lean that are structural
parts, each at the number of arguments that an application of its constant takes: the parts of the
categories and the functors that the theory states its systems by, and the parts of the terms of a
theorem, with the constants that a translator erases, reading their argument of an index in their
place.

## Implementation Notes

A list literal is structural, as an array literal holds the elements that the list holds.

A decided proposition is the proposition, which has a value only where a rule gives it one, such as
the order of the natural numbers.

The function that a morphism of a concrete category gives is the morphism, applied or not, as a
morphism of the category of types is a function in every target. The morphism of the category of
types that a function gives is a structural part rather than an erasure, so that a target that is
Lean, the round trip of the translator, gives the morphism back wherever the theory makes one.

The one value of the type of one value is structural, as every target writes it as the value that
its type of one value holds, and a state of a machine that a diagram of signals compiles into holds
it for every machine of a function.

The prefix of a resumption, {name}`Falkara.Simulation.Resumption.take`, is structural, as the
evaluation of a vector alone reads it, and no target writes it.
-/

-- The structural parts of the categories and the functors.
translation_rule CategoryTheory.Functor 4 structural functor
translation_rule CategoryTheory.Functor.obj 6 structural functorObject
translation_rule CategoryTheory.Functor.map 8 structural functorMap
translation_rule CategoryTheory.Category 1 structural category
translation_rule CategoryTheory.types 0 structural types
translation_rule CategoryTheory.ofTypeFunctor 3 structural typeFunctor
translation_rule CategoryTheory.Functor.id 2 structural identityFunctor
translation_rule CategoryTheory.CategoryStruct.id 3 structural identityMorphism
translation_rule CategoryTheory.CategoryStruct.comp 7 structural composition
translation_rule Quiver.Hom 4 structural hom
translation_rule TypeCat.Hom 2 structural typeHom
translation_rule Opposite 1 structural opposite
translation_rule Opposite.op 2 structural toOpposite
translation_rule Opposite.unop 2 structural fromOpposite

-- The structural parts of the terms of a theorem.
translation_rule Prod.mk 4 structural pair
translation_rule Prod.fst 3 structural first
translation_rule Prod.snd 3 structural second
translation_rule DFunLike.coe 6 structural coercion
translation_rule DFunLike.coe 5 erase 4
translation_rule CategoryTheory.ConcreteCategory.hom 9 erase 8
translation_rule TypeCat.ofHom 3 structural morphism
translation_rule Stream'.head 2 structural head
translation_rule Decidable.decide 2 erase 0
translation_rule Char.ofNat 1 structural characterLiteral
translation_rule OfNat.ofNat 3 at Nat structural naturalLiteral
translation_rule List.cons 3 structural arrayCons
translation_rule List.nil 1 structural arrayNil
translation_rule PUnit.unit 0 structural unitValue
translation_rule Falkara.Simulation.Resumption.take 4 structural resumptionPrefix
