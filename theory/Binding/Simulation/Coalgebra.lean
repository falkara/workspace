/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Translator.Export.Command
import Mathlib.CategoryTheory.Endofunctor.Algebra

/-!
# Coalgebra

The module gives the coalgebras of {module}`Mathlib.CategoryTheory.Endofunctor.Algebra`, which the
translator writes as TypeScript, their name and their comments there, as a module of the package of
the systems.
-/

export_api CategoryTheory.Endofunctor.Coalgebra
  r"A system that gives from every state its next step, in the shape that its endofunctor sets."
  (F → "Endofunctor")
  (V → "State")
  (str → "structure"
    r"The function that gives the next step of the system from a state.")
