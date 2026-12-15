module

import Catalog.Arithmetic.Modulo

example : Catalog.Arithmetic.modulo 7 3 = 1 := by decide +kernel

example : Catalog.Arithmetic.modulo (-7) 3 = 2 := by decide +kernel

example : Catalog.Arithmetic.modulo (-7) (-3) = 2 := by decide +kernel

example : Catalog.Arithmetic.modulo 7 0 = 7 := by decide +kernel
