module

import Catalog.Relation.NotEqualTo

example : Catalog.Relation.notEqualTo 1 1 = false := by decide +kernel

example : Catalog.Relation.notEqualTo 1 2 = true := by decide +kernel
