/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Translator.Lean.Export.Command
import all Catalog.System.Coalgebra

/-!
# Coalgebra

The module gives the coalgebras of the catalog, which the translator writes as TypeScript with the
comment of their item, the names of their parameters and of their field there, as a module of the
package of the systems.
-/

export_api Catalog.System.Coalgebra
  (F → "Endofunctor")
  (V → "State")
  (str → "structure"
    r"The function that gives the next step of the system from a state.")
