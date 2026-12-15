module

import Catalog.Logic.Implies

example : ∀ first second, Catalog.Logic.implies first second = (!first || second) := by
  decide +kernel
