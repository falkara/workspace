module

import Catalog.Order.Compare

example : Catalog.Order.compare 1 2 = .lt := by decide +kernel

example : Catalog.Order.compare 1 1 = .eq := by decide +kernel

example : Catalog.Order.compare 2 1 = .gt := by decide +kernel
