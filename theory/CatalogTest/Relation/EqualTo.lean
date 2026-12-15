module

import Catalog.Relation.EqualTo

example : Catalog.Relation.equalTo 1 1 = true := by decide +kernel

example : Catalog.Relation.equalTo 1 2 = false := by decide +kernel
