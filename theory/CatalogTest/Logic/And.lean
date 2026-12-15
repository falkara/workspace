module

import Catalog.Logic.And

example : ∀ first second, Catalog.Logic.and first second = (first && second) := by decide +kernel
