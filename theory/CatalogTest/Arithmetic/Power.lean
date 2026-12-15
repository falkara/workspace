module

import Catalog.Arithmetic.Power

example : Catalog.Arithmetic.power 2 3 = 8 := by decide +kernel

example : Catalog.Arithmetic.power 2 (-3) = 1 / 8 := by decide +kernel

example : Catalog.Arithmetic.power 0 0 = 1 := by decide +kernel

example : Catalog.Arithmetic.power 0 (-1) = 0 := by decide +kernel
