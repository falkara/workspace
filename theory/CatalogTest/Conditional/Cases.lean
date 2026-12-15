module

import Catalog.Conditional.Cases

example : Catalog.Conditional.cases .lt 1 2 3 = 1 := by decide +kernel

example : Catalog.Conditional.cases .eq 1 2 3 = 2 := by decide +kernel

example : Catalog.Conditional.cases .gt 1 2 3 = 3 := by decide +kernel
