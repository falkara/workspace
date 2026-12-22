module

import Catalog.System.Coalgebra

meta import Lean.Environment
meta import Design.Palette.Exportable

/-!
# Exportable

The palette finds the items of the catalog in an environment that it loads at run time, each with
the declaration that it forwards, its place, and its name.
-/

/--
info: [{ declaration := `CategoryTheory.Endofunctor.Coalgebra, place := "System", title := "Coalgebra" }]
-/
#guard_msgs in
#eval show IO (List Design.Exportable.Item) from do
  return Design.Exportable.itemsOf
    (← Lean.importModules #[{ module := `Catalog.System.Coalgebra }] {})
