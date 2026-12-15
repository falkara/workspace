module

import Catalog.Logic.Equivalent

example : ∀ first second, Catalog.Logic.equivalent first second = (first == second) := by
  decide +kernel
