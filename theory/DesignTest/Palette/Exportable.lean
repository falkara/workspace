module

import Catalog.System.Coalgebra
import Fixture

meta import Lean.Environment
meta import Design.Palette.Exportable

/-!
# Exportable

The module defines the check of the items that the palette finds in a catalog: the item
{lit}`Fixture/Catalog/Number` of the sample catalog by the declaration that it forwards, its place,
and its name, and an item under a namespace of the catalog of the theory by the path of the
namespace.

## Implementation Notes

The check reads each catalog from an environment of its own, as the palette finds the items at run
time.
-/

/-- info: [{ declaration := `Nat, place := "", title := "Number" }] -/
#guard_msgs in
#eval show IO (List Design.Exportable.Item) from do
  return Design.Exportable.itemsOf
    (← Lean.importModules #[{ module := `Fixture.Catalog.Number }] {}) `Fixture.Catalog

/--
info: [{ declaration := `CategoryTheory.Endofunctor.Coalgebra, place := "System", title := "Coalgebra" }]
-/
#guard_msgs in
#eval show IO (List Design.Exportable.Item) from do
  return Design.Exportable.itemsOf
    (← Lean.importModules #[{ module := `Catalog.System.Coalgebra }] {})
