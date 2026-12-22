module

import Catalog

meta import Lean.CoreM

/-!
# Catalog

What the catalog decides itself: the order of the operands, the base that a logarithm takes, and the
values at the edges that the descriptions of the items promise. The rest is Mathlib's.
-/

open Catalog

-- The order of the operands.
example : Affine.homothety 1 3 2 = 4 := by decide +kernel
example : Affine.lineMap 2 6 (1 / 4) = 3 := by decide +kernel
example : Affine.pointReflection 1 3 = -1 := by decide +kernel
example : Arithmetic.root 2 4 5 = 118920 / 100000 := by decide +kernel
example : Relation.greaterThan 2 1 = true := by decide +kernel
example : Relation.greaterThanOrEqualTo 2 1 = true := by decide +kernel
example : Conditional.cases .lt 1 2 3 = 1 := by decide +kernel
example : Conditional.cases .eq 1 2 3 = 2 := by decide +kernel
example : Conditional.cases .gt 1 2 3 = 3 := by decide +kernel

-- A negative base is no base, rather than its absolute value.
example : Arithmetic.logarithm 2 10 = 3 := by decide +kernel
example : Arithmetic.logarithm (-2) 10 = 0 := by decide +kernel

-- The edges.
example : Arithmetic.divide 1 0 = 0 := by decide +kernel
example : Arithmetic.modulo (-7) 3 = 2 := by decide +kernel
example : Arithmetic.modulo (-7) (-3) = 2 := by decide +kernel
example : Arithmetic.modulo 7 0 = 7 := by decide +kernel
example : Arithmetic.power 0 0 = 1 := by decide +kernel
example : Arithmetic.power 0 (-1) = 0 := by decide +kernel
example : Arithmetic.root (-8) 3 2 = 0 := by decide +kernel
example : Arithmetic.root 8 0 2 = 0 := by decide +kernel
example : Arithmetic.root 12345 2 (-1) = 110 := by decide +kernel
example : Arithmetic.logarithm 2 (-10) = 0 := by decide +kernel

-- The palette leaves out an item of a namespace that it does not know without a word, so every item
-- lies in the namespace that its folder names.
/-- info: [] -/
#guard_msgs in
#eval show Lean.CoreM (List Lean.Name) from do
  let header := (← Lean.getEnv).header
  return (header.moduleNames.zip header.moduleData).toList.flatMap fun (module, data) ↦
    data.constNames.toList.filter fun name ↦
      (`Catalog).isPrefixOf module && !name.isInternalDetail && !module.getPrefix.isPrefixOf name
