/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.CharP.Invertible
public import Mathlib.Algebra.Field.Rat
public import Mathlib.LinearAlgebra.AffineSpace.Midpoint

import Mathlib.Tactic.Ring.RingNF
import Translator.Source.Lean.Rule.Command

/-!
# Equation

The module lists the rules by which a translator reads the functions of Mathlib that a theorem
states by the primitives of a target, each at the number of arguments that the function takes, with
the theorem of every one: the absolute value of a rational number, and the line, the midpoint, the
point reflection, and the homothety of the rational numbers as an affine space over themselves.

## Implementation Notes

Mathlib states the affine functions over every ring, every module, and every torsor of the module,
and each theorem states its function at the rational numbers, where the scalar product is the
product, the difference of two points is their difference, and the translation of a point is the
sum.

A target takes no primitive for these functions, so it assumes nothing of them beyond what it
assumes of the sum, the difference, the product, the quotient, and the maximum.
-/

public section

namespace Translation.Equations

/-- The absolute value of a rational number is the greater of the number and its negation,
$`\lvert x \rvert = \max(x, -x)`. -/
theorem abs_eq (x : Rat) : |x| = max x (-x) :=
  rfl

/-- The line through two rational numbers takes a ratio to the first number moved by that ratio of
their difference, $`t (b - a) + a`. -/
theorem lineMap_eq (a b t : Rat) : (AffineMap.lineMap a b : Rat →ᵃ[Rat] Rat) t = t * (b - a) + a :=
  rfl

/-- The midpoint of two rational numbers is half their sum, $`(a + b) / 2`. -/
theorem midpoint_eq (a b : Rat) : midpoint Rat a b = (a + b) / 2 := by
  rw [midpoint_eq_smul_add, smul_eq_mul, invOf_eq_inv]
  ring

/-- The point reflection of a rational number in a center lies as far from the center on its other
side, $`c - x + c`. -/
theorem pointReflection_eq (c x : Rat) : Equiv.pointReflection c x = c - x + c :=
  rfl

/-- The homothety of a center and a ratio scales the distance of a rational number from the center
by the ratio, $`r (x - c) + c`. -/
theorem homothety_eq (c r x : Rat) :
    (AffineMap.homothety c r : Rat →ᵃ[Rat] Rat) x = r * (x - c) + c :=
  rfl

end Translation.Equations

translation_rule abs 4 at Rat equation Translation.Equations.abs_eq
translation_rule AffineMap.lineMap 9 at Rat equation Translation.Equations.lineMap_eq
translation_rule midpoint 10 at Rat equation Translation.Equations.midpoint_eq
translation_rule Equiv.pointReflection 5 at Rat equation Translation.Equations.pointReflection_eq
translation_rule AffineMap.homothety 9 at Rat equation Translation.Equations.homothety_eq
