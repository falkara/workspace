module

import Catalog.Relation.LessThanOrEqualTo

example : Catalog.Relation.lessThanOrEqualTo 1 1 = true := by decide +kernel

example : Catalog.Relation.lessThanOrEqualTo 2 1 = false := by decide +kernel
