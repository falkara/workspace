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
the box of {lit}`Editor.Box` that states it in a module of its own: the addition, the
subtraction, the multiplication, and the division of the field of the rational numbers, the minimum
and the maximum of their order, the decided comparisons of two rational numbers, whether the first
is less than the second, at most the second, or equal to it, the conjunction, the disjunction, the
negation, the material implication, the exclusive or, the equivalence, and the difference of the
Boolean algebra of the booleans, and the choice of one of two rational numbers by a boolean. Every
operation takes everything but its place in the palette from the declaration of its box, which the
palette names rather than imports, as the palette imports no mathematical module.
-/

public section

namespace Palette

/-- The boxes of the operations that the palette offers, in the order of the palette, which the
programs bring into the environment they run in. -/
def boxes : List Lean.Name := [
  `Editor.Box.Field.add,
  `Editor.Box.Field.subtract,
  `Editor.Box.Field.multiply,
  `Editor.Box.Field.divide,
  `Editor.Box.LinearOrder.minimum,
  `Editor.Box.LinearOrder.maximum,
  `Editor.Box.LinearOrder.lessThan,
  `Editor.Box.LinearOrder.atMost,
  `Editor.Box.LinearOrder.equal,
  `Editor.Box.BooleanAlgebra.and,
  `Editor.Box.BooleanAlgebra.or,
  `Editor.Box.BooleanAlgebra.not,
  `Editor.Box.BooleanAlgebra.implies,
  `Editor.Box.BooleanAlgebra.exclusiveOr,
  `Editor.Box.BooleanAlgebra.equivalent,
  `Editor.Box.BooleanAlgebra.difference,
  `Editor.Box.Bool.«if»]

/-- Gives the operations that the palette offers, in the order of the palette, or fails where the
declaration of a box is missing from the environment. -/
def operations : Lean.MetaM (List Operation) :=
  boxes.mapM Operation.ofBox

end Palette
