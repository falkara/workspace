module

import Catalog.Arithmetic.Logarithm

example : Catalog.Arithmetic.logarithm 2 10 = 3 := by decide +kernel

example : Catalog.Arithmetic.logarithm 10 (1 / 100) = -2 := by decide +kernel

example : Catalog.Arithmetic.logarithm 2 (1 / 3) = -2 := by decide +kernel

example : Catalog.Arithmetic.logarithm 1 5 = 0 := by decide +kernel

example : Catalog.Arithmetic.logarithm 2 (-5) = 0 := by decide +kernel
