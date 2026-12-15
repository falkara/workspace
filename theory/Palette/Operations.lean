/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Palette.Operation

/-!
# Operations

The module lists the operations of the palette of the editor in the order of the palette, each by
the box that states it in a module of its own, an item of the catalog or, until its item moves
there, a declaration of {lit}`Operation.Box`: the addition, the
subtraction, the multiplication, and the division of the rational numbers, the power of one to an
integer exponent, its root rounded down to a number of decimal places, its logarithm rounded down to
an integer, the modulo of two integers, the minimum and the maximum of two rational numbers in
their order and the ordering of the first relative to the second, the decided relations of two
rational numbers, whether the first is equal to the second, not equal to it, less than it, less than
or equal to it, greater than it, or greater than or equal to it, the conjunction, the disjunction,
the negation, the material implication, the exclusive or, the equivalence, and the
difference of the Boolean algebra of the booleans, and the choice of one of two rational numbers by
a boolean. Every operation takes everything but its place in the palette from the declaration of its
box, which the palette names rather than imports, as the palette imports no mathematical module.
-/

public section

namespace Palette

/-- The boxes of the operations that the palette offers, in the order of the palette, which the
programs bring into the environment they run in. -/
def boxes : List Lean.Name := [
  `Catalog.Arithmetic.add,
  `Catalog.Arithmetic.subtract,
  `Catalog.Arithmetic.multiply,
  `Catalog.Arithmetic.divide,
  `Catalog.Arithmetic.power,
  `Catalog.Arithmetic.root,
  `Catalog.Arithmetic.logarithm,
  `Catalog.Arithmetic.modulo,
  `Catalog.Order.minimum,
  `Catalog.Order.maximum,
  `Catalog.Order.compare,
  `Catalog.Relation.equalTo,
  `Catalog.Relation.notEqualTo,
  `Catalog.Relation.lessThan,
  `Catalog.Relation.lessThanOrEqualTo,
  `Catalog.Relation.greaterThan,
  `Catalog.Relation.greaterThanOrEqualTo,
  `Operation.Box.BooleanAlgebra.and,
  `Operation.Box.BooleanAlgebra.or,
  `Operation.Box.BooleanAlgebra.not,
  `Operation.Box.BooleanAlgebra.implies,
  `Operation.Box.BooleanAlgebra.exclusiveOr,
  `Operation.Box.BooleanAlgebra.equivalent,
  `Operation.Box.BooleanAlgebra.difference,
  `Operation.Box.Bool.«if»]

/-- Gives the operations that the palette offers, in the order of the palette, or fails where the
declaration of a box is missing from the environment. -/
def operations : Lean.MetaM (List Operation) :=
  boxes.mapM Operation.ofBox

end Palette
