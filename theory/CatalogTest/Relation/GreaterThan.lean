module

import Catalog.Relation.GreaterThan

example : Catalog.Relation.greaterThan 2 1 = true := by decide +kernel

example : Catalog.Relation.greaterThan 1 1 = false := by decide +kernel
