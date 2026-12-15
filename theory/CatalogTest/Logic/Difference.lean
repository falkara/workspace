module

import Catalog.Logic.Difference

example : ∀ first second, Catalog.Logic.difference first second = (first && !second) := by
  decide +kernel
