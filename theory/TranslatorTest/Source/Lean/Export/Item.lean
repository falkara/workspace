module

import Catalog.Category.Functor
import Catalog.Category.PFunctor
import Catalog.System.Coalgebra
import Falkara.Simulation.Coalgebra.StreamCoalgebra
meta import Lean.Environment
meta import Translator.Source.Lean.Export.Item

/-!
# Item

The module defines the check of the export that an item of the catalog gives the declaration that
it forwards: the comment from the first paragraph of the documentation of the item, and the comment
of every field from the documentation that Mathlib gives the field. The members of an item follow it
in the order of their lines, each with the declaration of the item as its owner. A declaration of
the theory takes its comment from the first paragraph of its own documentation, without its source.

## Implementation Notes

The check reads the catalog from an environment of its own, as a program reads the items at run
time.
-/

open Translator.Source.Lean

/--
info: [(`CategoryTheory.Endofunctor.Coalgebra,
    "A system that gives from every state its next step, in the shape that its endofunctor sets."),
  (`V, "carrier of the coalgebra"), (`str, "structure morphism of the coalgebra")]
-/
#guard_msgs in
#eval show IO (List (Lean.Name × String)) from do
  let exports ← Export.itemExportsOf
    (← Lean.importModules #[{ module := `Catalog.System.Coalgebra }] {})
  -- The item alone, which stands before its members.
  return (exports.take 1).flatMap fun exported ↦
    (exported.declaration, exported.comment) :: exported.clauses.map fun clause ↦
      (clause.binder, clause.comment.getD "")

/--
info: [(`CategoryTheory.Functor, none), (`CategoryTheory.Functor.id, some `CategoryTheory.Functor),
  (`CategoryTheory.Functor.comp, some `CategoryTheory.Functor),
  (`CategoryTheory.Functor.const, some `CategoryTheory.Functor)]
-/
#guard_msgs in
#eval show IO (List (Lean.Name × Option Lean.Name)) from do
  let exports ← Export.itemExportsOf
    (← Lean.importModules #[{ module := `Catalog.Category.Functor }] {})
  return exports.map fun exported ↦ (exported.declaration, exported.owner?)

/-- info: (12, [some `PFunctor]) -/
#guard_msgs in
#eval show IO (Nat × List (Option Lean.Name)) from do
  -- The item owns every member, one that lies under another member included.
  let exports ← Export.itemExportsOf
    (← Lean.importModules #[{ module := `Catalog.Category.PFunctor }] {})
  return (exports.length, ((exports.drop 1).map (·.owner?)).eraseDups)

/--
info: some "A stream coalgebra, which gives from every state an output and the next state in a monad."
-/
#guard_msgs in
#eval show IO (Option String) from do
  let exports ← Export.theoryExportsOf
    (← Lean.importModules #[{ module := `Falkara.Simulation.Coalgebra.StreamCoalgebra }] {})
  return (exports.find? (·.declaration == `Falkara.Simulation.StreamCoalgebra)).map (·.comment)
