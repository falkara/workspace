module

import Catalog.Relation.GreaterThanOrEqualTo

example : Catalog.Relation.greaterThanOrEqualTo 1 1 = true := by decide +kernel

example : Catalog.Relation.greaterThanOrEqualTo 1 2 = false := by decide +kernel
