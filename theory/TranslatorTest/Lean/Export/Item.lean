module

import Catalog.System.Coalgebra
meta import Lean.Environment
meta import Translator.Lean.Export.Item

/-!
# Item

The module defines the check of the export that an item of the catalog gives the declaration that
it forwards: the comment from the first paragraph of the documentation of the item, and the comment
of every field from the documentation that Mathlib gives the field.

## Implementation Notes

The check reads the catalog from an environment of its own, as a program reads the items at run
time.
-/

open Translator.Lean

/--
info: [(`CategoryTheory.Endofunctor.Coalgebra,
    "A system that gives from every state its next step, in the shape that its endofunctor sets."),
  (`V, "carrier of the coalgebra"), (`str, "structure morphism of the coalgebra")]
-/
#guard_msgs in
#eval show IO (List (Lean.Name × String)) from do
  let exports ← Export.itemExportsOf
    (← Lean.importModules #[{ module := `Catalog.System.Coalgebra }] {})
  return exports.flatMap fun exported ↦
    (exported.declaration, exported.comment) :: exported.clauses.map fun clause ↦
      (clause.binder, clause.comment.getD "")
