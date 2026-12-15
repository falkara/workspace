module

import Catalog.Logic.Or

example : ∀ first second, Catalog.Logic.or first second = (first || second) := by decide +kernel
