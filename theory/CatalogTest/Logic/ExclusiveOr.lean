module

import Catalog.Logic.ExclusiveOr

example : ∀ first second, Catalog.Logic.exclusiveOr first second = (first != second) := by
  decide +kernel
