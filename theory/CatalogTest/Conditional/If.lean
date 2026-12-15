module

import Catalog.Conditional.If

example : Catalog.Conditional.if true 1 2 = 1 := by decide +kernel

example : Catalog.Conditional.if false 1 2 = 2 := by decide +kernel
