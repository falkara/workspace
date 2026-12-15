module

import Catalog.Arithmetic.Divide

example : Catalog.Arithmetic.divide 6 3 = 2 := by decide +kernel

example : Catalog.Arithmetic.divide 1 0 = 0 := by decide +kernel
