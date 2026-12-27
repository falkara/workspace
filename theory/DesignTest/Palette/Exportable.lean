module

import Catalog.Category.Functor
import Catalog.Category.PFunctor
import Catalog.Category.W
import Catalog.System.Coalgebra
import Fixture

meta import Lean.Environment
meta import Design.Palette.Exportable
meta import Translator.Driver.Translate

/-!
# Exportable

The module defines the check of the items that the palette finds in a catalog: the item
{lit}`Fixture/Catalog/Number` of the sample catalog by the declaration that it forwards, its place,
and its name, and an item under a namespace of the catalog of the theory by the path of the
namespace. The palette offers every item of the catalog with its members where no library exports
it, tells of each by itself whether a package can hold it, and gives one that no package can hold
what its type names as what it needs first.

## Implementation Notes

The check reads each catalog from an environment of its own, as the palette finds the items at run
time.
-/

/-- info: [{ declaration := `Nat, place := "", title := "Number" }] -/
#guard_msgs in
#eval show IO (List Design.Exportable.Item) from do
  return Design.Exportable.itemsOf
    (← Lean.importModules #[{ module := `Fixture.Catalog.Number }] {}) `Fixture.Catalog

/-- info: [("System", "Coalgebra"), ("System/Coalgebra/Hom", "Hom.id")] -/
#guard_msgs in
#eval show IO (List (String × String)) from do
  -- A member under another member takes its whole path under the item as its title.
  let items := Design.Exportable.itemsOf
    (← Lean.importModules #[{ module := `Catalog.System.Coalgebra }] {})
  return [`CategoryTheory.Endofunctor.Coalgebra, `CategoryTheory.Endofunctor.Coalgebra.Hom.id]
    |>.filterMap fun name ↦
      (items.find? (·.declaration == name)).map fun item ↦ (item.place, item.title)

/--
info: PFunctor.W in Category: true
PFunctor.W.head: true
PFunctor.W.children: true
PFunctor.W.dest: true
PFunctor.W.mk: false
-/
#guard_msgs in
#eval show IO Unit from do
  let environment ← Lean.importModules #[{ module := `Catalog.Category.W }] {}
  let declarations ← Translator.Driver.runIn environment
    (Design.Exportable.declarationsOf `Falkara.Simulation (fun _ ↦ return none) (fun _ ↦ return [])
      fun exported ↦ return exported.declaration != `PFunctor.W.mk)
  -- The place of an item, which a member has none of, and whether a package can hold it.
  declarations.forM fun declaration ↦ do
    let place := (declaration.catalog.map (s!" in {·}")).getD ""
    IO.println s!"{declaration.name}{place}: {declaration.translated}"

/--
info: [(`PFunctor.W, [`PFunctor]), (`PFunctor, []), (`CategoryTheory.Endofunctor.Coalgebra, [])]
-/
#guard_msgs in
#eval show IO (List (Lean.Name × List Lean.Name)) from do
  let environment ← Lean.importModules #[{ module := `Catalog.Category.W },
    { module := `Catalog.Category.PFunctor }, { module := `Catalog.System.Coalgebra },
    { module := `Catalog.Category.Functor }] {}
  -- The translator writes the coalgebra alone, whose counterpart names nothing here, so the
  -- coalgebra takes no need from its members, which a package leaves out.
  let declarations ← Translator.Driver.runIn environment
    (Design.Exportable.declarationsOf `Falkara.Simulation (fun _ ↦ return none) (fun _ ↦ return [])
      fun exported ↦ return exported.declaration == `CategoryTheory.Endofunctor.Coalgebra)
  return declarations.filterMap fun declaration ↦
    if declaration.catalog.isSome && declaration.name != `CategoryTheory.Functor then
      some (declaration.name, declaration.references)
    else none
