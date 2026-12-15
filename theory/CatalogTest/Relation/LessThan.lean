module

import Catalog.Relation.LessThan

example : Catalog.Relation.lessThan 1 2 = true := by decide +kernel

example : Catalog.Relation.lessThan 1 1 = false := by decide +kernel
