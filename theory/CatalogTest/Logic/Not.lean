module

import Catalog.Logic.Not

example : ∀ value, Catalog.Logic.not value = !value := by decide +kernel
