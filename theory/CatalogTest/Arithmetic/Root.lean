module

import Catalog.Arithmetic.Root

example : Catalog.Arithmetic.root 2 2 3 = 1414 / 1000 := by decide +kernel

example : Catalog.Arithmetic.root (27 / 8) 3 5 = 3 / 2 := by decide +kernel

example : Catalog.Arithmetic.root 12345 2 (-1) = 110 := by decide +kernel

example : Catalog.Arithmetic.root (-8) 3 2 = 0 := by decide +kernel

example : Catalog.Arithmetic.root 8 0 2 = 0 := by decide +kernel
